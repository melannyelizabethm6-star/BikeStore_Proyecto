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
async function datosExport(tipo, f) {
  if (tipo === 'ventas') {
    const v = await ventas(f);
    return { titulo: 'Informe de ventas', columnas: ['fecha', 'pedidos', 'ventas'], filas: v.ventas_por_dia,
      resumen: [`Total ventas: ${v.total_ventas}`, `Pedidos: ${v.cantidad_pedidos}`, `Unidades vendidas: ${v.unidades_vendidas}`] };
  }
  if (tipo === 'productos-mas-vendidos') {
    const r = await productosMasVendidos(f, 50);
    return { titulo: 'Productos más vendidos', columnas: ['nombre_producto', 'nombre_categoria', 'unidades_vendidas', 'total_vendido'], filas: r.productos, resumen: [] };
  }
  if (tipo === 'pedidos') {
    const r = await pedidos(f);
    return { titulo: 'Cantidad de pedidos', columnas: ['numero_pedido', 'fecha_pedido', 'cliente', 'metodo_pago', 'total'], filas: r.pedidos,
      resumen: [`Pedidos: ${r.cantidad_pedidos}`] };
  }
  throw new AppError("Tipo de informe inválido (use 'ventas', 'productos-mas-vendidos' o 'pedidos')", 400);
}

async function exportar(tipo, formato, f) {
  const d = await datosExport(tipo, f);
  if (!d.filas.length) throw new AppError('No hay datos para exportar con los filtros seleccionados', 404);
  if (formato === 'excel') {
    const wb = new ExcelJS.Workbook();
    const ws = wb.addWorksheet(d.titulo.slice(0, 30));
    ws.columns = d.columnas.map((c) => ({ header: c, key: c, width: 24 }));
    d.filas.forEach((x) => ws.addRow(x));
    ws.getRow(1).font = { bold: true };
    return { buffer: Buffer.from(await wb.xlsx.writeBuffer()), mime: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', nombre: `${tipo}.xlsx` };
  }
  if (formato === 'pdf') {
    const buffer = await new Promise((resolve, reject) => {
      const doc = new PDFDocument({ margin: 40 }); const ch = [];
      doc.on('data', (c) => ch.push(c)); doc.on('end', () => resolve(Buffer.concat(ch))); doc.on('error', reject);
      doc.fontSize(16).text(`Bike Store - ${d.titulo}`).moveDown(0.5).fontSize(10);
      d.resumen.forEach((r) => doc.text(r));
      doc.moveDown().font('Helvetica-Bold').text(d.columnas.join('  |  ')).font('Helvetica');
      d.filas.forEach((x) => doc.text(d.columnas.map((c) => x[c]).join('  |  ')));
      doc.end();
    });
    return { buffer, mime: 'application/pdf', nombre: `${tipo}.pdf` };
  }
  throw new AppError("Formato inválido (use 'excel' o 'pdf')", 400);
}

module.exports = { ventas, productosMasVendidos, pedidos, alertas, tablero, exportar };
