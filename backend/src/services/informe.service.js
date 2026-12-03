const ExcelJS = require('exceljs');
const PDFDocument = require('pdfkit');
const env = require('../config/env');
const { query } = require('../config/db');
const AppError = require('../utils/AppError');
const { validarFechas } = require('../utils/validators');
const { redondear } = require('../utils/format');

function filtros({ fecha_inicio, fecha_fin, id_categoria }) {
  validarFechas(fecha_inicio, fecha_fin);
  const where = []; const params = [];
  if (fecha_inicio) { where.push('DATE(pe.fecha_pedido) >= ?'); params.push(fecha_inicio); }
  if (fecha_fin) { where.push('DATE(pe.fecha_pedido) <= ?'); params.push(fecha_fin); }
  if (id_categoria) {
    if (!Number.isInteger(Number(id_categoria))) throw new AppError('id_categoria debe ser un número', 400);
    where.push('p.id_categoria = ?'); params.push(Number(id_categoria));
  }
  return { sql: where.length ? 'WHERE ' + where.join(' AND ') : '', params };
}

// Líneas vendidas de pedidos pagados (todo se calcula, nada se almacena)
const FROM_VENTAS = `FROM pedido pe
   JOIN contiene ct ON ct.id_carrito = pe.id_carrito
   JOIN producto p ON p.id_producto = ct.id_producto`;

async function ventas(f) {
  const { sql, params } = filtros(f);
  const [r] = await query(
    `SELECT COALESCE(SUM(ct.cantidad * ct.precio_unitario),0) AS total_ventas,
            COUNT(DISTINCT pe.numero_pedido) AS cantidad_pedidos,
            COALESCE(SUM(ct.cantidad),0) AS unidades_vendidas ${FROM_VENTAS} ${sql}`, params);
  const porDia = await query(
    `SELECT DATE(pe.fecha_pedido) AS fecha, COUNT(DISTINCT pe.numero_pedido) AS pedidos,
            SUM(ct.cantidad * ct.precio_unitario) AS ventas ${FROM_VENTAS} ${sql}
      GROUP BY DATE(pe.fecha_pedido) ORDER BY fecha`, params);
  return { total_ventas: redondear(r.total_ventas), cantidad_pedidos: r.cantidad_pedidos,
    unidades_vendidas: Number(r.unidades_vendidas), ventas_por_dia: porDia,
    mensaje: r.cantidad_pedidos ? undefined : 'No hay ventas para los filtros seleccionados' };
}

async function productosMasVendidos(f, limite = 10) {
  const { sql, params } = filtros(f);
  const filas = await query(
    `SELECT p.id_producto, p.nombre_producto, c.nombre_categoria,
            SUM(ct.cantidad) AS unidades_vendidas, SUM(ct.cantidad * ct.precio_unitario) AS total_vendido
       ${FROM_VENTAS} JOIN categoria c ON c.id_categoria = p.id_categoria ${sql}
      GROUP BY p.id_producto, p.nombre_producto, c.nombre_categoria
      ORDER BY unidades_vendidas DESC, total_vendido DESC LIMIT ${Number(limite)}`, params);
  return { productos: filas.map((x) => ({ ...x, unidades_vendidas: Number(x.unidades_vendidas) })),
    mensaje: filas.length ? undefined : 'No hay ventas para los filtros seleccionados' };
}

async function pedidos(f) {
  const { sql, params } = filtros(f);
  const filas = await query(
    `SELECT pe.numero_pedido, pe.fecha_pedido, u.nombre_usuario AS cliente, mp.nombre_metodo AS metodo_pago,
            SUM(ct.cantidad * ct.precio_unitario) AS total
       ${FROM_VENTAS}
       JOIN carrito ca ON ca.id_carrito = pe.id_carrito JOIN usuario u ON u.id_usuario = ca.id_usuario
       JOIN pago_simulado ps ON ps.numero_pedido = pe.numero_pedido
       JOIN metodo_pago mp ON mp.id_metodo_pago = ps.id_metodo_pago ${sql}
      GROUP BY pe.numero_pedido, pe.fecha_pedido, u.nombre_usuario, mp.nombre_metodo
      ORDER BY pe.numero_pedido DESC`, params);
  return { cantidad_pedidos: filas.length, pedidos: filas,
    mensaje: filas.length ? undefined : 'No hay pedidos para los filtros seleccionados' };
}

async function alertas() {
  const filas = await query(
    `SELECT p.id_producto, p.nombre_producto, c.nombre_categoria, p.cantidad_stock,
            CASE WHEN p.cantidad_stock = 0 THEN 'Agotado' ELSE 'Existencias bajas' END AS alerta
       FROM producto p JOIN categoria c ON c.id_categoria = p.id_categoria
      WHERE p.estado_producto = 'Activo' AND p.cantidad_stock <= ?
      ORDER BY p.cantidad_stock, p.nombre_producto`, [env.stockBajoUmbral]);
  return { umbral_existencias_bajas: env.stockBajoUmbral, total_alertas: filas.length, alertas: filas,
    mensaje: filas.length ? undefined : 'No hay productos con alertas de inventario' };
}

async function tablero(f) {
  const v = await ventas(f);
  const top = await productosMasVendidos(f, 5);
  const al = await alertas();
  const [c] = await query(`SELECT
      (SELECT COUNT(*) FROM producto WHERE estado_producto='Activo') AS productos_activos,
      (SELECT COUNT(*) FROM categoria WHERE estado_categoria='Activo') AS categorias_activas,
      (SELECT COUNT(*) FROM usuario WHERE rol_usuario='Cliente' AND estado_usuario='Activo') AS clientes_activos`);
  return { filtros: { fecha_inicio: f.fecha_inicio || null, fecha_fin: f.fecha_fin || null, id_categoria: f.id_categoria || null },
    total_ventas: v.total_ventas, cantidad_pedidos: v.cantidad_pedidos, unidades_vendidas: v.unidades_vendidas,
    productos_mas_vendidos: top.productos, total_alertas_inventario: al.total_alertas, ...c };
}

// ----- Exportación (HU 14) -----
// Columnas con nombre legible y tipo (texto, número, dinero, fecha) para Excel y PDF
const COLS = {
  ventas: [['fecha', 'Fecha', 'fecha', 16], ['pedidos', 'Pedidos', 'num', 12], ['ventas', 'Ventas (COP)', 'cop', 20]],
  'productos-mas-vendidos': [['puesto', 'N.º', 'num', 7], ['nombre_producto', 'Producto', 'txt', 44], ['nombre_categoria', 'Categoría', 'txt', 16], ['unidades_vendidas', 'Unidades', 'num', 12], ['total_vendido', 'Total vendido (COP)', 'cop', 22]],
  pedidos: [['numero_pedido', 'Pedido', 'num', 10], ['fecha_pedido', 'Fecha y hora', 'fechahora', 20], ['cliente', 'Cliente', 'txt', 30], ['metodo_pago', 'Método de pago', 'txt', 26], ['total', 'Total (COP)', 'cop', 18]]
};
const cop = (n) => '$' + String(Math.round(Number(n) || 0)).replace(/\B(?=(\d{3})+(?!\d))/g, '.');
const dmy = (s) => { const [d, h] = String(s || '').split(' '); const [y, m, dd] = (d || '').split('-'); return y ? `${dd}/${m}/${y}${h ? ' ' + h.slice(0, 5) : ''}` : ''; };
const ahora = () => { const d = new Date(); const z = (n) => String(n).padStart(2, '0'); return `${z(d.getDate())}/${z(d.getMonth() + 1)}/${d.getFullYear()} ${z(d.getHours())}:${z(d.getMinutes())}`; };

async function datosExport(tipo, f) {
  if (!COLS[tipo]) throw new AppError("Tipo de informe inválido (use 'ventas', 'productos-mas-vendidos' o 'pedidos')", 400);
  let filas, resumen, titulo;
  if (tipo === 'ventas') {
    const v = await ventas(f);
    titulo = 'Informe de ventas';
    filas = v.ventas_por_dia.map((d) => ({ fecha: String(d.fecha).slice(0, 10), pedidos: Number(d.pedidos), ventas: Number(d.ventas) }));
    resumen = [['Total ventas', cop(v.total_ventas)], ['Pedidos', String(v.cantidad_pedidos)], ['Unidades vendidas', String(v.unidades_vendidas)]];
  } else if (tipo === 'productos-mas-vendidos') {
    const r = await productosMasVendidos(f, 50);
    titulo = 'Productos más vendidos';
    filas = r.productos.map((x, i) => ({ puesto: i + 1, ...x, total_vendido: Number(x.total_vendido) }));
    resumen = [['Productos', String(filas.length)], ['Unidades vendidas', String(filas.reduce((a, x) => a + x.unidades_vendidas, 0))], ['Total vendido', cop(filas.reduce((a, x) => a + x.total_vendido, 0))]];
  } else {
    const r = await pedidos(f);
    titulo = 'Informe de pedidos';
    filas = r.pedidos.map((x) => ({ ...x, total: Number(x.total) }));
    resumen = [['Pedidos', String(r.cantidad_pedidos)], ['Total vendido', cop(filas.reduce((a, x) => a + x.total, 0))], ['Promedio por pedido', cop(filas.length ? filas.reduce((a, x) => a + x.total, 0) / filas.length : 0)]];
  }
  let categoria = 'Todas';
  if (f.id_categoria) { const [c] = await query('SELECT nombre_categoria FROM categoria WHERE id_categoria = ?', [Number(f.id_categoria)]); categoria = c ? c.nombre_categoria : '—'; }
  const filtrosTxt = `Desde: ${f.fecha_inicio ? dmy(f.fecha_inicio) : 'el inicio'}   ·   Hasta: ${f.fecha_fin ? dmy(f.fecha_fin) : 'hoy'}   ·   Categoría: ${categoria}`;
  return { tipo, titulo, columnas: COLS[tipo], filas, resumen, filtrosTxt };
}

/* ----- Excel: título, filtros, resumen, tabla con formato de pesos/fechas, totales y filtro ----- */
async function excel(d) {
  const VERDE = 'FF5E9E1E', AZUL = 'FF0E1A24', CLARO = 'FFF3F8EC', BORDE = { style: 'thin', color: { argb: 'FFD1D5DB' } };
  const wb = new ExcelJS.Workbook(); wb.creator = 'Bike Store';
  const ws = wb.addWorksheet(d.titulo.slice(0, 30), { views: [{ state: 'frozen', ySplit: 8, showGridLines: false }],
    pageSetup: { orientation: 'landscape', fitToPage: true, fitToWidth: 1, fitToHeight: 0, paperSize: 9 } });
  const n = d.columnas.length;
  ws.columns = d.columnas.map(([, , , w]) => ({ width: w }));
  ws.mergeCells(1, 1, 1, n); ws.getCell(1, 1).value = `BIKE STORE  ·  ${d.titulo}`;
  ws.getCell(1, 1).font = { bold: true, size: 16, color: { argb: 'FFFFFFFF' }, name: 'Arial' };
  ws.getCell(1, 1).fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: AZUL } };
  ws.getCell(1, 1).alignment = { vertical: 'middle', indent: 1 }; ws.getRow(1).height = 30;
  ws.mergeCells(2, 1, 2, n); ws.getCell(2, 1).value = `Generado: ${ahora()}`;
  ws.mergeCells(3, 1, 3, n); ws.getCell(3, 1).value = d.filtrosTxt;
  [2, 3].forEach((r) => { ws.getCell(r, 1).font = { size: 10, color: { argb: 'FF4B5563' }, name: 'Arial' }; ws.getCell(r, 1).alignment = { indent: 1 }; });
  d.resumen.forEach(([k, v], i) => { // fila 5: etiquetas, fila 6: valores
    const c = Math.min(i + 1, n);
    ws.getCell(5, c).value = k; ws.getCell(5, c).font = { size: 9, color: { argb: 'FF6B7280' }, name: 'Arial' };
    ws.getCell(6, c).value = v; ws.getCell(6, c).font = { bold: true, size: 13, color: { argb: VERDE }, name: 'Arial' };
    [5, 6].forEach((r) => { ws.getCell(r, c).fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: CLARO } }; ws.getCell(r, c).alignment = { horizontal: 'left', indent: 1 }; });
  });
  const H = 8;
  d.columnas.forEach(([, label, tipo], i) => {
    const c = ws.getCell(H, i + 1); c.value = label;
    c.font = { bold: true, color: { argb: 'FFFFFFFF' }, name: 'Arial' }; c.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: VERDE } };
    c.alignment = { horizontal: ['num', 'cop'].includes(tipo) ? 'right' : 'left', vertical: 'middle' }; c.border = { top: BORDE, bottom: BORDE, left: BORDE, right: BORDE };
  });
  ws.getRow(H).height = 22;
  d.filas.forEach((x, k) => {
    const r = H + 1 + k;
    d.columnas.forEach(([key, , tipo], i) => {
      const c = ws.getCell(r, i + 1); let v = x[key];
      if (tipo === 'fecha') { v = new Date(`${String(v).slice(0, 10)}T00:00:00`); c.numFmt = 'dd/mm/yyyy'; }
      else if (tipo === 'fechahora') { v = new Date(String(v).replace(' ', 'T')); c.numFmt = 'dd/mm/yyyy hh:mm'; }
      else if (tipo === 'cop') { v = Number(v); c.numFmt = '"$"#,##0'; }
      else if (tipo === 'num') v = Number(v);
      c.value = v; c.font = { name: 'Arial', size: 10 }; c.border = { bottom: BORDE };
      c.alignment = { horizontal: ['num', 'cop'].includes(tipo) ? 'right' : (tipo.startsWith('fecha') ? 'center' : 'left') };
      if (k % 2) c.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFF9FAFB' } };
    });
  });
  const ult = H + d.filas.length, tot = ult + 1;
  ws.getCell(tot, 1).value = 'TOTAL'; ws.getCell(tot, 1).font = { bold: true, name: 'Arial' };
  d.columnas.forEach(([key, , tipo], i) => {
    if (i === 0 || !['num', 'cop'].includes(tipo) || ['puesto', 'numero_pedido'].includes(key)) return;
    const col = ws.getColumn(i + 1).letter, c = ws.getCell(tot, i + 1);
    c.value = { formula: `SUM(${col}${H + 1}:${col}${ult})`, result: d.filas.reduce((a, x) => a + Number(x[key]), 0) };
    c.numFmt = tipo === 'cop' ? '"$"#,##0' : '0'; c.font = { bold: true, name: 'Arial' }; c.alignment = { horizontal: 'right' };
  });
  for (let i = 1; i <= n; i++) { const c = ws.getCell(tot, i); c.border = { top: { style: 'medium', color: { argb: VERDE } } }; c.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: CLARO } }; }
  ws.autoFilter = { from: { row: H, column: 1 }, to: { row: ult, column: n } };
  return Buffer.from(await wb.xlsx.writeBuffer());
}

/* ----- PDF: encabezado de marca, filtros, tarjetas de resumen, gráfico lineal (ventas) y tabla paginada ----- */
function pdf(d) {
  return new Promise((resolve, reject) => {
    const doc = new PDFDocument({ size: 'A4', margin: 40, bufferPages: true, info: { Title: `Bike Store - ${d.titulo}` } });
    const ch = []; doc.on('data', (c) => ch.push(c)); doc.on('end', () => resolve(Buffer.concat(ch))); doc.on('error', reject);
    const AZUL = '#0E1A24', VERDE = '#5E9E1E', LIMA = '#8CC63F', GRIS = '#6B7280', X0 = 40, W = doc.page.width - 80;
    // Encabezado
    doc.rect(0, 0, doc.page.width, 78).fill(AZUL);
    doc.circle(X0 + 20, 39, 20).lineWidth(3).stroke(LIMA);
    doc.fillColor('#fff').font('Helvetica-Bold').fontSize(11).text('BS', X0 + 8, 33, { width: 24, align: 'center' });
    doc.fillColor('#fff').font('Helvetica-Bold').fontSize(18).text('BIKE STORE', X0 + 52, 22);
    doc.fillColor(LIMA).font('Helvetica-Bold').fontSize(8).text('TIENDA ONLINE', X0 + 52, 44, { characterSpacing: 2 });
    doc.fillColor('#fff').font('Helvetica-Bold').fontSize(13).text(d.titulo, X0, 24, { width: W, align: 'right' });
    doc.fillColor('#cbd5e1').font('Helvetica').fontSize(8).text(`Generado: ${ahora()}`, X0, 44, { width: W, align: 'right' });
    doc.fillColor(GRIS).fontSize(9).text(d.filtrosTxt, X0, 92, { width: W });
    // Tarjetas de resumen
    let y = 112; const cw = (W - 20) / 3;
    d.resumen.forEach(([k, v], i) => {
      const x = X0 + i * (cw + 10);
      doc.roundedRect(x, y, cw, 50, 8).fill('#F3F8EC');
      doc.rect(x, y, 4, 50).fill(VERDE);
      doc.fillColor(GRIS).font('Helvetica').fontSize(8).text(k.toUpperCase(), x + 14, y + 10, { width: cw - 20 });
      doc.fillColor(AZUL).font('Helvetica-Bold').fontSize(15).text(v, x + 14, y + 24, { width: cw - 20 });
    });
    y += 70;
    if (d.tipo === 'ventas' && d.filas.length) y = graficoPdf(doc, d.filas, X0, y, W, { AZUL, VERDE, LIMA, GRIS }) + 16;
    // Tabla
    const totalW = d.columnas.reduce((a, c) => a + c[3], 0), anchos = d.columnas.map((c) => (c[3] / totalW) * W);
    const der = (t) => ['num', 'cop'].includes(t);
    const valor = (x, [k, , t]) => (t === 'cop' ? cop(x[k]) : t === 'fecha' || t === 'fechahora' ? dmy(x[k]) : String(x[k] ?? ''));
    const encabezado = () => {
      doc.rect(X0, y, W, 22).fill(VERDE); let x = X0;
      d.columnas.forEach((c, i) => { doc.fillColor('#fff').font('Helvetica-Bold').fontSize(9).text(c[1], x + 6, y + 7, { width: anchos[i] - 12, align: der(c[2]) ? 'right' : 'left', lineBreak: false }); x += anchos[i]; });
      y += 22;
    };
    encabezado();
    d.filas.forEach((f, k) => {
      if (y > doc.page.height - 70) { doc.addPage(); y = 40; encabezado(); }
      if (k % 2) doc.rect(X0, y, W, 20).fill('#F9FAFB');
      let x = X0;
      d.columnas.forEach((c, i) => { doc.fillColor('#111827').font('Helvetica').fontSize(9).text(valor(f, c), x + 6, y + 6, { width: anchos[i] - 12, align: der(c[2]) ? 'right' : 'left', lineBreak: false, ellipsis: true }); x += anchos[i]; });
      doc.moveTo(X0, y + 20).lineTo(X0 + W, y + 20).lineWidth(0.5).stroke('#E5E7EB');
      y += 20;
    });
    // Fila de total
    if (y > doc.page.height - 70) { doc.addPage(); y = 40; }
    doc.rect(X0, y, W, 22).fill('#F3F8EC'); doc.moveTo(X0, y).lineTo(X0 + W, y).lineWidth(1.5).stroke(VERDE);
    let x = X0;
    d.columnas.forEach((c, i) => {
      let t = '';
      if (i === 0) t = 'TOTAL';
      else if (der(c[2]) && !['puesto', 'numero_pedido'].includes(c[0])) { const s = d.filas.reduce((a, f) => a + Number(f[c[0]]), 0); t = c[2] === 'cop' ? cop(s) : String(s); }
      doc.fillColor(AZUL).font('Helvetica-Bold').fontSize(9).text(t, x + 6, y + 7, { width: anchos[i] - 12, align: i && der(c[2]) ? 'right' : 'left', lineBreak: false });
      x += anchos[i];
    });
    // Pie de página en todas las hojas
    const r = doc.bufferedPageRange();
    for (let i = 0; i < r.count; i++) {
      doc.switchToPage(i);
      doc.fillColor(GRIS).font('Helvetica').fontSize(8).text(`Bike Store · ${d.titulo}`, X0, doc.page.height - 30, { width: W / 2, lineBreak: false });
      doc.text(`Página ${i + 1} de ${r.count}`, X0 + W / 2, doc.page.height - 30, { width: W / 2, align: 'right', lineBreak: false });
    }
    doc.end();
  });
}

// Gráfico lineal de ventas por día (días sin ventas en 0) dibujado con vectores
function graficoPdf(doc, filas, X0, y, W, C) {
  const mapa = {}; filas.forEach((f) => { mapa[f.fecha] = f.ventas; });
  const ini = new Date(filas[0].fecha + 'T00:00:00'), fin = new Date(filas[filas.length - 1].fecha + 'T00:00:00');
  if ((fin - ini) / 864e5 < 6) ini.setTime(fin.getTime() - 6 * 864e5);
  const serie = [];
  for (let d = new Date(ini); d <= fin && serie.length < 400; d.setDate(d.getDate() + 1)) {
    const k = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
    serie.push([k, mapa[k] || 0]);
  }
  doc.fillColor(C.AZUL).font('Helvetica-Bold').fontSize(11).text('Gráfico lineal de ventas por día', X0, y); y += 18;
  const H = 150, L = 58, top = Math.max(...serie.map((s) => s[1])) || 1;
  const paso = Math.pow(10, Math.floor(Math.log10(top))), tope = Math.ceil(top / paso) * paso;
  const gx = X0 + L, gw = W - L - 6, X = (i) => gx + (serie.length === 1 ? gw / 2 : (i * gw) / (serie.length - 1)), Y = (v) => y + H - (v / tope) * H;
  for (let k = 0; k <= 4; k++) {
    const v = (tope * k) / 4, yy = Y(v);
    doc.moveTo(gx, yy).lineTo(gx + gw, yy).lineWidth(0.5).stroke('#E5E7EB');
    doc.fillColor(C.GRIS).font('Helvetica').fontSize(7).text(cop(v), X0, yy - 4, { width: L - 6, align: 'right', lineBreak: false });
  }
  doc.save().moveTo(X(0), y + H); serie.forEach((s, i) => doc.lineTo(X(i), Y(s[1]))); doc.lineTo(X(serie.length - 1), y + H).closePath().fillOpacity(0.15).fill(C.LIMA).restore();
  doc.moveTo(X(0), Y(serie[0][1])); serie.forEach((s, i) => { if (i) doc.lineTo(X(i), Y(s[1])); }); doc.lineWidth(2).strokeColor(C.VERDE).stroke();
  serie.forEach((s, i) => { if (s[1]) doc.circle(X(i), Y(s[1]), 3).fill(C.VERDE); });
  const cada = Math.max(1, Math.ceil(serie.length / 8));
  serie.forEach((s, i) => { if (i % cada === 0 || i === serie.length - 1) doc.fillColor(C.GRIS).fontSize(7).text(dmy(s[0]).slice(0, 5), X(i) - 20, y + H + 4, { width: 40, align: 'center', lineBreak: false }); });
  return y + H + 16;
}

async function exportar(tipo, formato, f) {
  if (!['excel', 'pdf'].includes(formato)) throw new AppError("Formato inválido (use 'excel' o 'pdf')", 400);
  const d = await datosExport(tipo, f);
  if (!d.filas.length) throw new AppError('No hay datos para exportar con los filtros seleccionados', 404);
  const fechaArchivo = new Date().toISOString().slice(0, 10);
  if (formato === 'excel') return { buffer: await excel(d), mime: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', nombre: `bikestore-${tipo}-${fechaArchivo}.xlsx` };
  return { buffer: await pdf(d), mime: 'application/pdf', nombre: `bikestore-${tipo}-${fechaArchivo}.pdf` };
}

module.exports = { ventas, productosMasVendidos, pedidos, alertas, tablero, exportar };
