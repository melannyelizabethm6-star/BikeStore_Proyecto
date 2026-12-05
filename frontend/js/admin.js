/* ===== Bike Store – panel de administración (HU 07–20, 22) =====
   Consume /api/admin/* con el token del Administrador. */

let atab = 'dash';
const ADM = {
  df: { fecha_inicio: '', fecha_fin: '', id_categoria: '' },           // filtros del tablero
  ir: { sub: 'ventas', fecha_inicio: '', fecha_fin: '', id_categoria: '' }, // filtros de informes
  pf: { buscar: '', categoria: '', estado: '' },                        // filtros de productos
  uf: { buscar: '', rol: '', estado: '' },                              // filtros de usuarios
  categorias: []
};
const qs = (o) => { const q = new URLSearchParams(); Object.entries(o).forEach(([k, v]) => { if (v !== '' && v != null) q.set(k, v); }); const s = q.toString(); return s ? '?' + s : ''; };
const box = (h, b) => `<div class="bg-gray-900 border border-gray-800 rounded-2xl p-5"><h3 class="font-bold mb-3">${h}</h3>${b}</div>`;
const kpi = (l, v) => `<div class="bg-gray-900 border border-gray-800 rounded-2xl p-5"><div class="text-xs text-gray-400">${l}</div><div class="text-2xl font-black mt-1">${v}</div></div>`;
const bars = (rows, unit) => { const mx = Math.max(1, ...rows.map((r) => Number(r[1]))); return rows.map(([l, v]) => `<div class="mb-2"><div class="flex justify-between text-xs mb-1 gap-2"><span>${esc(l)}</span><span>${unit(v)}</span></div><div class="h-2 bg-gray-800 rounded"><div class="h-2 bg-brand-orange rounded" style="width:${(Number(v) / mx) * 100}%"></div></div></div>`).join(''); };
const tbl = (head, rows) => `<div class="overflow-x-auto max-h-96 custom-scrollbar"><table class="w-full text-xs"><thead class="text-gray-400 text-left sticky top-0 bg-gray-900"><tr>${head.map((h) => `<th scope="col" class="p-2">${esc(h)}</th>`).join('')}</tr></thead><tbody>${rows.map((r) => `<tr class="border-t border-gray-800">${r.map((c) => `<td class="p-2">${esc(c)}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`;
const vacio = (t) => `<p class="py-12 text-center text-gray-400">${esc(t)}</p>`;
const uds = (v) => v + ' uds';

async function cargarCategoriasAdmin() {
  try { ADM.categorias = (await api('/admin/categorias')).categorias; } catch (e) { ADM.categorias = []; }
  return ADM.categorias;
}
const optCategorias = (sel, todas = true) => (todas ? '<option value="">Todas</option>' : '') + ADM.categorias.map((c) => `<option value="${c.id_categoria}" ${String(c.id_categoria) === String(sel) ? 'selected' : ''}>${esc(c.nombre_categoria)}${c.estado_categoria === 'Inactivo' ? ' (inactiva)' : ''}</option>`).join('');

async function renderAdmin() {
  if (!esAdmin()) return;
  const tabs = [['dash', 'Tablero'], ['rep', 'Informes'], ['prod', 'Productos'], ['cat', 'Categorías'], ['users', 'Usuarios']];
  $('admin-tabs').innerHTML = tabs.map(([k, l]) => `<button onclick="goTab('${k}')" aria-pressed="${atab === k}" class="px-4 py-2 rounded-xl text-sm font-bold ${atab === k ? 'bg-brand-orange text-white' : 'bg-gray-800 text-gray-300 hover:bg-gray-700'}">${l}</button>`).join('');
  const body = $('admin-body');
  // Mientras carga se conserva la altura actual: así la página no se encoge y el pie de página no "salta" a la vista
  body.style.minHeight = Math.max(body.offsetHeight, Math.round(window.innerHeight * 0.7)) + 'px';
  body.innerHTML = '<p class="text-gray-400 text-sm">Cargando…</p>';
  try {
    if (!ADM.categorias.length || atab === 'cat') await cargarCategoriasAdmin();
    body.innerHTML = await { dash: dashHtml, rep: repHtml, prod: prodHtml, cat: catHtml, users: usersHtml }[atab]();
  } catch (e) { body.innerHTML = vacio(e.message); }
  body.style.minHeight = '';
  refreshIcons();
}
function goTab(k) { atab = k; renderAdmin(); }

/* --- Barra de filtros fecha / categoría (tablero e informes) --- */
function filtroBar(pref, f, aplicar, limpiar) {
  return `<div class="flex flex-wrap items-end gap-3 mb-2 p-4 bg-gray-900 border border-gray-800 rounded-2xl"><label class="text-xs text-gray-300" for="${pref}-from">Fecha inicial<input id="${pref}-from" type="date" value="${esc(f.fecha_inicio)}" class="${FI}"></label><label class="text-xs text-gray-300" for="${pref}-to">Fecha final<input id="${pref}-to" type="date" value="${esc(f.fecha_fin)}" class="${FI}"></label><label class="text-xs text-gray-300" for="${pref}-cat">Categoría<select id="${pref}-cat" class="${FI}">${optCategorias(f.id_categoria)}</select></label><button onclick="${aplicar}" class="px-4 py-2 bg-brand-orange hover:bg-brand-orangeHover text-xs font-bold rounded-xl">Aplicar filtro</button><button onclick="${limpiar}" class="px-4 py-2 border border-gray-700 hover:bg-gray-800 text-xs font-bold rounded-xl">Limpiar filtro</button></div><p id="${pref}-err" role="alert" class="field-err mb-4"></p>`;
}
function leerFiltro(pref, destino) {
  const a = $(pref + '-from').value, b = $(pref + '-to').value;
  if (a && b && a > b) { $(pref + '-err').textContent = 'La fecha inicial no puede ser mayor que la fecha final'; return false; }
  Object.assign(destino, { fecha_inicio: a, fecha_fin: b, id_categoria: $(pref + '-cat').value });
  return true;
}
const soloFiltros = (f) => ({ fecha_inicio: f.fecha_inicio, fecha_fin: f.fecha_fin, id_categoria: f.id_categoria });

/* ====================== Tablero (HU 11) y alertas (HU 22) ====================== */
function applyDf() { if (leerFiltro('df', ADM.df)) renderAdmin(); }
function clearDf() { ADM.df = { fecha_inicio: '', fecha_fin: '', id_categoria: '' }; renderAdmin(); }
async function dashHtml() {
  const [{ tablero: t }, { informe: v }, al] = await Promise.all([api('/admin/tablero' + qs(ADM.df)), api('/admin/informes/ventas' + qs(ADM.df)), api('/admin/alertas')]);
  ADM.al = { lista: al.alertas, umbral: al.umbral_existencias_bajas, mensaje: al.mensaje, filtro: 'todas', buscar: '', pag: 0 };
  ADM.firma = firmaVentas(t);
  vigilarCompras();
  return filtroBar('df', ADM.df, 'applyDf()', 'clearDf()') +
    `<div id="dash-kpis">${kpisHtml(t)}</div>` +
    `<div id="dash-chart" class="mb-6">${graficoVentasHtml(v, ADM.df)}</div>` +
    `<div class="grid lg:grid-cols-2 gap-6"><div id="dash-top">${topVendidosHtml(t.productos_mas_vendidos)}</div><div id="al-box" class="dash-panel bg-gray-900 border border-gray-800 rounded-2xl p-4 sm:p-5">${alertasHtml()}</div></div>`;
}
const kpisHtml = (t) => `<div class="grid grid-cols-2 lg:grid-cols-3 gap-3 sm:gap-4 mb-6">${kpi('Ventas totales', money(t.total_ventas))}${kpi('Cantidad de pedidos', t.cantidad_pedidos)}${kpi('Unidades vendidas', t.unidades_vendidas)}${kpi('Productos activos', t.productos_activos)}${kpi('Categorías activas', t.categorias_activas)}${kpi('Clientes activos', t.clientes_activos)}</div>`;
const firmaVentas = (t) => `${t.cantidad_pedidos}|${t.total_ventas}|${t.unidades_vendidas}`;

/* El gráfico se actualiza solo cuando hay una compra nueva: cada 10 s se consulta el tablero
   y solo si cambió (pedidos, ventas o unidades) se vuelve a dibujar. No se guarda nada nuevo en la BD. */
function vigilarCompras() {
  clearInterval(ADM.timer);
  ADM.timer = setInterval(async () => {
    const enTablero = atab === 'dash' && $('dash-chart') && !$('view-admin').classList.contains('hidden');
    if (!enTablero) { clearInterval(ADM.timer); return; }
    if (document.hidden) return;
    try {
      const { tablero: t } = await api('/admin/tablero' + qs(ADM.df));
      if (firmaVentas(t) === ADM.firma) return;
      const [{ informe: v }, al] = await Promise.all([api('/admin/informes/ventas' + qs(ADM.df)), api('/admin/alertas')]);
      ADM.firma = firmaVentas(t);
      $('dash-kpis').innerHTML = kpisHtml(t);
      $('dash-chart').innerHTML = graficoVentasHtml(v, ADM.df, true);
      $('dash-top').innerHTML = topVendidosHtml(t.productos_mas_vendidos);
      Object.assign(ADM.al, { lista: al.alertas, mensaje: al.mensaje });
      pintarAlertas();
      toast('Nueva compra registrada: tablero actualizado');
    } catch (e) { /* se reintenta en la siguiente vuelta */ }
  }, 10000);
}

/* ---------- Gráfico lineal de ventas por día (SVG, sin librerías) ---------- */
const diaIso = (d) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
const MESES = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
const diaCorto = (iso) => { const [, m, d] = iso.split('-'); return `${Number(d)} ${MESES[Number(m) - 1]}`; };
const moneyCorto = (n) => (n >= 1e6 ? '$' + (n / 1e6).toFixed(n % 1e6 ? 1 : 0).replace('.', ',') + ' M' : n >= 1e3 ? '$' + Math.round(n / 1e3) + ' mil' : '$' + n);
/* Completa con 0 los días sin ventas, entre la primera venta (o la fecha inicial del filtro) y hoy (o la fecha final). Mínimo 7 días. */
function serieDias(porDia, f) {
  const mapa = {}; porDia.forEach((d) => { mapa[String(d.fecha).slice(0, 10)] = d; });
  const hoy = diaIso(new Date());
  let fin = f.fecha_fin || hoy; if (!f.fecha_fin && porDia.length) { const u = String(porDia[porDia.length - 1].fecha).slice(0, 10); if (u > fin) fin = u; }
  let ini = f.fecha_inicio || (porDia.length ? String(porDia[0].fecha).slice(0, 10) : fin);
  const d0 = new Date(ini + 'T00:00:00'), d1 = new Date(fin + 'T00:00:00');
  if ((d1 - d0) / 864e5 < 6 && !f.fecha_inicio) d0.setTime(d1.getTime() - 6 * 864e5);
  const out = [];
  for (let d = new Date(d0); d <= d1 && out.length < 400; d.setDate(d.getDate() + 1)) {
    const k = diaIso(d), x = mapa[k];
    out.push({ fecha: k, ventas: x ? Number(x.ventas) : 0, pedidos: x ? Number(x.pedidos) : 0 });
  }
  return out;
}
function lineaSvg(serie) {
  const W = 760, H = 260, L = 64, R = 18, T = 16, B = 34, w = W - L - R, h = H - T - B;
  const mxv = Math.max(...serie.map((p) => p.ventas));
  const paso = mxv ? Math.pow(10, Math.floor(Math.log10(mxv))) : 1;
  const tope = mxv ? Math.ceil(mxv / paso) * paso : 100000;
  const X = (i) => L + (serie.length === 1 ? w / 2 : (i * w) / (serie.length - 1));
  const Y = (v) => T + h - (v / tope) * h;
  const pts = serie.map((p, i) => `${X(i).toFixed(1)},${Y(p.ventas).toFixed(1)}`);
  const lineasY = [0, 1, 2, 3, 4].map((k) => { const v = (tope * k) / 4, y = Y(v).toFixed(1); return `<line x1="${L}" x2="${W - R}" y1="${y}" y2="${y}" class="ch-grid"/><text x="${L - 8}" y="${y}" dy="4" text-anchor="end" class="ch-txt">${moneyCorto(v)}</text>`; }).join('');
  const cada = Math.max(1, Math.ceil(serie.length / 8));
  const etiquetasX = serie.map((p, i) => (i % cada === 0 || i === serie.length - 1) && !(i !== serie.length - 1 && serie.length - 1 - i < cada / 2) ? `<text x="${X(i).toFixed(1)}" y="${H - 10}" text-anchor="middle" class="ch-txt">${diaCorto(p.fecha)}</text>` : '').join('');
  const puntos = serie.map((p, i) => `<circle cx="${X(i).toFixed(1)}" cy="${Y(p.ventas).toFixed(1)}" r="${p.pedidos ? 4.5 : 2.5}" class="${p.pedidos ? 'ch-dot' : 'ch-dot0'}"><title>${diaCorto(p.fecha)}: ${money(p.ventas)} (${p.pedidos} ${p.pedidos === 1 ? 'pedido' : 'pedidos'})</title></circle>`).join('');
  return `<svg viewBox="0 0 ${W} ${H}" class="w-full h-auto" role="img" aria-label="Gráfico lineal de ventas por día"><defs><linearGradient id="ch-area" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8CC63F" stop-opacity=".35"/><stop offset="1" stop-color="#8CC63F" stop-opacity="0"/></linearGradient></defs>${lineasY}
    <polygon points="${X(0).toFixed(1)},${T + h} ${pts.join(' ')} ${X(serie.length - 1).toFixed(1)},${T + h}" fill="url(#ch-area)"/>
    <polyline points="${pts.join(' ')}" class="ch-line"/>${puntos}${etiquetasX}</svg>`;
}
function graficoVentasHtml(v, f, nuevo = false, vivo = true) {
  const serie = serieDias(v.ventas_por_dia || [], f);
  const conVentas = serie.filter((p) => p.pedidos).length;
  const hora = new Date().toLocaleTimeString('es-CO', { hour: '2-digit', minute: '2-digit', second: '2-digit' });
  return `<div class="dash-panel bg-gray-900 border border-gray-800 rounded-2xl p-4 sm:p-5 ${nuevo ? 'ch-flash' : ''}">
    <div class="flex flex-wrap items-start justify-between gap-2 mb-2"><div><h3 class="font-bold">Gráfico lineal de ventas por día</h3><p class="text-[11px] text-gray-400">Valor vendido cada día (pedidos pagados). Pase el mouse sobre un punto para ver el detalle.</p></div>
    ${vivo ? `<span class="ch-live text-[11px] font-bold"><span class="ch-pulse" aria-hidden="true"></span>Se actualiza solo con cada compra · ${hora}</span>` : ''}</div>
    ${conVentas ? lineaSvg(serie) : '<p class="text-sm text-gray-400 py-16 text-center">No hay ventas para los filtros seleccionados</p>'}
    <div class="flex flex-wrap gap-x-6 gap-y-1 text-xs text-gray-400 mt-2"><span>Total del periodo: <b class="ch-val">${money(v.total_ventas || 0)}</b></span><span>Pedidos: <b class="ch-val">${v.cantidad_pedidos || 0}</b></span><span>Días con ventas: <b class="ch-val">${conVentas} de ${serie.length}</b></span></div></div>`;
}

/* Productos más vendidos: ranking compacto (máx. 5 del backend), altura fija */
function topVendidosHtml(lista) {
  const cuerpo = !lista.length
    ? '<p class="text-sm text-gray-400 py-10 text-center">No hay ventas para los filtros seleccionados</p>'
    : (() => {
      const mx = Math.max(1, ...lista.map((p) => Number(p.unidades_vendidas)));
      return `<ol class="space-y-2">${lista.map((p, i) => `<li class="rank-row flex items-center gap-3 p-2.5 rounded-xl bg-gray-800/60">
        <span class="rank-badge rank-${i + 1} shrink-0 w-8 h-8 rounded-full flex items-center justify-center text-xs font-black">${i + 1}</span>
        <div class="min-w-0 flex-1"><div class="flex justify-between gap-2 text-xs"><span class="font-bold truncate" title="${esc(p.nombre_producto)}">${esc(p.nombre_producto)}</span><span class="shrink-0 font-bold text-brand-orange">${uds(p.unidades_vendidas)}</span></div>
        <div class="text-[10px] text-gray-400 truncate">${esc(p.nombre_categoria)} · ${money(p.total_vendido)}</div>
        <div class="h-1.5 bg-gray-800 rounded mt-1"><div class="h-1.5 bg-brand-orange rounded" style="width:${(Number(p.unidades_vendidas) / mx) * 100}%"></div></div></div></li>`).join('')}</ol>`;
    })();
  return `<div class="dash-panel bg-gray-900 border border-gray-800 rounded-2xl p-4 sm:p-5"><div class="flex items-center justify-between gap-2 mb-3"><h3 class="font-bold">Productos más vendidos</h3><button onclick="ADM.ir.sub='top';goTab('rep')" class="text-xs font-bold text-brand-orange hover:underline">Ver informe →</button></div>${cuerpo}</div>`;
}

/* Alertas de inventario (HU 22): resumen + filtro + búsqueda + paginación, sin alargar el tablero */
const AL_POR_PAG = 6;
function alertasHtml() {
  const a = ADM.al;
  if (!a.lista.length) return `<h3 class="font-bold mb-3">Alertas de inventario</h3><p class="text-sm text-gray-400 py-10 text-center">${esc(a.mensaje || 'No hay alertas de inventario')}</p>`;
  const agot = a.lista.filter((p) => !p.cantidad_stock).length, bajas = a.lista.length - agot;
  const b = a.buscar.trim().toLowerCase();
  const filtrada = a.lista.filter((p) => (a.filtro === 'todas' || (a.filtro === 'agotado' ? !p.cantidad_stock : p.cantidad_stock > 0))
    && (!b || p.nombre_producto.toLowerCase().includes(b)));
  const paginas = Math.max(1, Math.ceil(filtrada.length / AL_POR_PAG));
  a.pag = Math.min(a.pag, paginas - 1);
  const ini = a.pag * AL_POR_PAG, vis = filtrada.slice(ini, ini + AL_POR_PAG);
  const chip = (k, l, n, cls) => `<button onclick="alFiltro('${k}')" aria-pressed="${a.filtro === k}" class="al-chip ${cls} ${a.filtro === k ? 'is-on' : ''} flex-1 min-w-0 rounded-xl px-3 py-2 text-left"><div class="text-lg font-black leading-none">${n}</div><div class="text-[10px] font-bold uppercase truncate">${l}</div></button>`;
  const filas = vis.length ? vis.map((p) => `<li class="flex items-center gap-3 py-2 border-t border-gray-800 first:border-t-0">
      <span class="shrink-0 w-9 text-center text-sm font-black ${p.cantidad_stock ? 'text-yellow-400' : 'text-red-400'}">${p.cantidad_stock}</span>
      <div class="min-w-0 flex-1"><div class="text-xs font-semibold truncate" title="${esc(p.nombre_producto)}">${esc(p.nombre_producto)}</div><div class="text-[10px] text-gray-400 truncate">${esc(p.nombre_categoria)}</div></div>
      <span class="shrink-0 text-[10px] font-bold px-2 py-0.5 rounded-md ${p.cantidad_stock ? 'bg-yellow-500 text-black' : 'bg-red-600 text-white'}">${p.cantidad_stock ? 'Bajo' : 'Agotado'}</span></li>`).join('')
    : '<li class="text-xs text-gray-400 py-6 text-center">Sin resultados</li>';
  return `<div class="flex items-center justify-between gap-2 mb-3"><h3 class="font-bold">Alertas de inventario</h3><span class="text-[10px] text-gray-400">Umbral: ${a.umbral} uds</span></div>
    <div class="flex gap-2 mb-3">${chip('todas', 'Todas', a.lista.length, 'al-all')}${chip('agotado', 'Agotados', agot, 'al-out')}${chip('bajo', 'Existencias bajas', bajas, 'al-low')}</div>
    <label class="sr-only" for="al-q">Buscar producto en alertas</label><input id="al-q" type="search" value="${esc(a.buscar)}" oninput="alBuscar(this.value)" placeholder="Buscar producto…" class="w-full mb-2 bg-gray-950 border border-gray-800 rounded-xl px-3 py-2 text-xs">
    <ul class="min-h-[17rem]">${filas}</ul>
    <div class="flex items-center justify-between gap-2 pt-3 border-t border-gray-800 text-xs"><button onclick="alPag(-1)" ${a.pag === 0 ? 'disabled' : ''} class="px-3 py-1.5 rounded-lg bg-gray-800 hover:bg-gray-700 font-bold disabled:opacity-40">‹ Anterior</button><span class="text-gray-400">${filtrada.length ? `${ini + 1}–${ini + vis.length} de ${filtrada.length}` : '0 de 0'}</span><button onclick="alPag(1)" ${a.pag >= paginas - 1 ? 'disabled' : ''} class="px-3 py-1.5 rounded-lg bg-gray-800 hover:bg-gray-700 font-bold disabled:opacity-40">Siguiente ›</button></div>`;
}
function pintarAlertas(foco) {
  $('al-box').innerHTML = alertasHtml();
  if (foco === 'q') { const i = $('al-q'); i.focus(); i.setSelectionRange(i.value.length, i.value.length); }
}
function alFiltro(k) { ADM.al.filtro = k; ADM.al.pag = 0; pintarAlertas(); }
function alBuscar(v) { ADM.al.buscar = v; ADM.al.pag = 0; pintarAlertas('q'); }
function alPag(d) { ADM.al.pag += d; pintarAlertas(); }

/* ====================== Informes (HU 12–14) ====================== */
const TIPOS = { ventas: 'ventas', top: 'productos-mas-vendidos', pedidos: 'pedidos' };
function applyIr() { if (leerFiltro('ir', ADM.ir)) renderAdmin(); }
function clearIr() { Object.assign(ADM.ir, { fecha_inicio: '', fecha_fin: '', id_categoria: '' }); renderAdmin(); }
function subIr(k) { ADM.ir.sub = k; renderAdmin(); }
async function repHtml() {
  const f = soloFiltros(ADM.ir), sub = ADM.ir.sub;
  const subs = [['ventas', 'Ventas'], ['top', 'Productos más vendidos'], ['pedidos', 'Pedidos']];
  const barra = `<div class="flex flex-wrap items-center justify-between gap-3 mb-4"><div class="flex flex-wrap gap-2">${subs.map(([k, l]) => `<button onclick="subIr('${k}')" aria-pressed="${sub === k}" class="px-3 py-2 rounded-lg text-xs font-bold ${sub === k ? 'bg-gray-900 text-white ring-2 ring-inset ring-brand-teal' : 'bg-gray-800 text-gray-400 hover:bg-gray-700'}">${l}</button>`).join('')}</div><div class="flex gap-2"><button onclick="exportRep('excel',this)" class="px-4 py-2 bg-brand-teal text-black text-xs font-bold rounded-xl">Exportar a Excel</button><button onclick="exportRep('pdf',this)" class="px-4 py-2 border border-gray-700 hover:bg-gray-800 text-xs font-bold rounded-xl">Exportar a PDF</button></div></div>`;
  let cuerpo;
  if (sub === 'ventas') {
    const { informe: r } = await api('/admin/informes/ventas' + qs(f));
    cuerpo = r.cantidad_pedidos
      ? `<div class="grid sm:grid-cols-3 gap-4 mb-6">${kpi('Total ventas', money(r.total_ventas))}${kpi('Pedidos', r.cantidad_pedidos)}${kpi('Unidades vendidas', r.unidades_vendidas)}</div><div>${box('Ventas por día', tbl(['Fecha', 'Pedidos', 'Ventas'], r.ventas_por_dia.map((d) => [d.fecha, d.pedidos, money(d.ventas)])))}</div><div class="mt-6">${graficoVentasHtml(r, f, false, false)}</div>`
      : vacio(r.mensaje);
  } else if (sub === 'top') {
    const { informe: r } = await api('/admin/informes/productos-mas-vendidos' + qs(f));
    cuerpo = r.productos.length
      ? `<div class="grid lg:grid-cols-2 gap-6">${box('Productos más vendidos', tbl(['Producto', 'Categoría', 'Unidades', 'Total vendido'], r.productos.map((p) => [p.nombre_producto, p.nombre_categoria, p.unidades_vendidas, money(p.total_vendido)])))}${box('Gráfico de barras: unidades vendidas', bars(r.productos.map((p) => [p.nombre_producto, p.unidades_vendidas]), uds))}</div>`
      : vacio(r.mensaje);
  } else {
    const { informe: r } = await api('/admin/informes/pedidos' + qs(f));
    cuerpo = r.pedidos.length
      ? `<div class="grid sm:grid-cols-3 gap-4 mb-6">${kpi('Cantidad de pedidos', r.cantidad_pedidos)}</div>${box('Pedidos', tbl(['Pedido', 'Fecha', 'Cliente', 'Método de pago', 'Total'], r.pedidos.map((p) => [p.numero_pedido, fecha(p.fecha_pedido), p.cliente, p.metodo_pago, money(p.total)])))}`
      : vacio(r.mensaje);
  }
  return barra + filtroBar('ir', ADM.ir, 'applyIr()', 'clearIr()') + cuerpo;
}
async function exportRep(formato, btn) {
  // Se exporta con las fechas que están en pantalla; si el rango es inválido no se genera archivo
  if (!leerFiltro('ir', ADM.ir)) return;
  $('ir-err').textContent = '';
  await conCarga(btn, async () => {
    try {
      const r = await api('/admin/informes/exportar' + qs({ tipo: TIPOS[ADM.ir.sub], formato, ...soloFiltros(ADM.ir) }), { raw: true });
      descargarBlob(r);
      toast('Archivo generado: ' + r.nombre);
    } catch (e) { toast(e.message || 'No fue posible generar el archivo, intente nuevamente', false); }
  });
}

/* ====================== Productos (HU 07, 09, 10, 20) ====================== */
/* Paginación de tablas del panel (productos y usuarios): 20 filas por página */
const POR_PAG = 20;
ADM.pg = { prod: 0, users: 0 };
function paginar(clave, lista) {
  const paginas = Math.max(1, Math.ceil(lista.length / POR_PAG));
  ADM.pg[clave] = Math.min(ADM.pg[clave], paginas - 1);
  const ini = ADM.pg[clave] * POR_PAG, vis = lista.slice(ini, ini + POR_PAG);
  const nav = lista.length <= POR_PAG ? '' : `<div class="flex flex-wrap items-center justify-between gap-2 mt-3 text-xs"><button onclick="irPag('${clave}',-1)" ${ADM.pg[clave] === 0 ? 'disabled' : ''} class="px-3 py-2 rounded-lg bg-gray-800 hover:bg-gray-700 font-bold disabled:opacity-40">‹ Anterior</button><span class="text-gray-400">${ini + 1}–${ini + vis.length} de ${lista.length} · página ${ADM.pg[clave] + 1} de ${paginas}</span><button onclick="irPag('${clave}',1)" ${ADM.pg[clave] >= paginas - 1 ? 'disabled' : ''} class="px-3 py-2 rounded-lg bg-gray-800 hover:bg-gray-700 font-bold disabled:opacity-40">Siguiente ›</button></div>`;
  return { vis, nav };
}
function irPag(clave, d) { ADM.pg[clave] += d; renderAdmin().then(() => $('admin-body').scrollIntoView({ block: 'start', behavior: 'smooth' })); }
function setPf(campo, v) { ADM.pf[campo] = v; ADM.pg.prod = 0; renderAdmin(); }
async function prodHtml() {
  const { productos } = await api('/admin/productos' + qs(ADM.pf));
  const filtros = `<div class="flex flex-wrap gap-3 mb-4 items-end"><label class="text-xs text-gray-300 w-full sm:w-auto">Buscar<input value="${esc(ADM.pf.buscar)}" placeholder="Nombre del producto (Enter)" onchange="setPf('buscar',this.value.trim())" class="${FI} w-full sm:w-64"></label><label class="text-xs text-gray-300">Categoría<select onchange="setPf('categoria',this.value)" class="${FI}">${optCategorias(ADM.pf.categoria)}</select></label><label class="text-xs text-gray-300">Estado<select onchange="setPf('estado',this.value)" class="${FI}"><option value="">Todos</option><option ${ADM.pf.estado === 'Activo' ? 'selected' : ''}>Activo</option><option ${ADM.pf.estado === 'Inactivo' ? 'selected' : ''}>Inactivo</option></select></label><button onclick="openProdForm()" class="ml-auto px-4 py-2 bg-brand-orange hover:bg-brand-orangeHover text-xs font-bold rounded-xl">Registrar producto</button></div>`;
  const filtrando = ADM.pf.buscar || ADM.pf.categoria || ADM.pf.estado;
  const pg = paginar('prod', productos);
  const filas = pg.vis.map((p) => `<tr class="border-t border-gray-800 ${p.estado_producto === 'Activo' ? '' : 'opacity-60'}"><td class="p-3"><div class="flex items-center gap-3"><img src="${esc(assetUrl(p.imagen_url, p.nombre_categoria))}" alt="" class="w-10 h-10 rounded-lg object-contain bg-white"><span>${esc(p.nombre_producto)}</span></div></td><td>${esc(p.nombre_categoria)}</td><td>${money(p.precio_producto)}</td><td class="${p.cantidad_stock <= LOW ? 'text-yellow-400 font-bold' : ''}">${p.cantidad_stock}</td><td>${esc(p.estado_producto)}</td><td class="p-3"><div class="flex gap-3 text-xs font-bold"><button onclick="openProdForm(${p.id_producto})" class="text-brand-teal underline">Actualizar</button>${p.estado_producto === 'Activo' ? `<button onclick="confirmBox('¿Seguro de inactivar este producto? Dejará de aparecer en el catálogo','Inactivar',()=>estadoProd(${p.id_producto},'inactivar'))" class="text-red-400 underline">Inactivar</button>` : `<button onclick="confirmBox('¿Seguro de activar este producto?','Activar',()=>estadoProd(${p.id_producto},'activar'))" class="text-brand-teal underline">Activar</button>`}</div></td></tr>`).join('');
  const msg = productos.length ? '' : `<tr><td colspan="6" class="p-8 text-center text-gray-400">${filtrando ? 'No se encontraron productos con el criterio indicado' : 'No hay productos registrados. Por favor registre un producto primero'}</td></tr>`;
  return filtros + `<div class="overflow-x-auto bg-gray-900 border border-gray-800 rounded-2xl"><table class="w-full text-sm"><thead class="text-xs text-gray-400 text-left"><tr><th scope="col" class="p-3">Producto</th><th scope="col">Categoría</th><th scope="col">Precio (COP)</th><th scope="col">Cantidad</th><th scope="col">Estado</th><th scope="col" class="p-3">Acciones</th></tr></thead><tbody>${filas}${msg}</tbody></table></div>${pg.nav}`;
}
async function estadoProd(id, accion) {
  try { const r = await api(`/admin/productos/${id}/${accion}`, { method: 'PATCH' }); toast(r.message); }
  catch (e) { toast(e.message, false); }
  renderAdmin();
}
async function openProdForm(id) {
  let p = null;
  if (id) { try { p = (await api('/admin/productos/' + id)).producto; } catch (e) { return toast(e.message, false); } }
  await cargarCategoriasAdmin();
  const opts = ADM.categorias.filter((c) => c.estado_categoria === 'Activo' || (p && c.id_categoria === p.id_categoria));
  showModal(`<h2 class="text-xl font-black mb-4 pr-10">${p ? 'Actualizar producto' : 'Registrar producto'}</h2><form onsubmit="saveProd(event,${p ? p.id_producto : 'null'})" novalidate>${inp('n-name', 'Nombre', 'text', '', 'maxlength="100"')}<div class="mb-3"><span class="block text-xs font-semibold text-gray-300 mb-1">Imagen del producto${p ? ' – opcional' : ''}</span><div class="flex gap-3 items-start"><img id="n-prev" src="${p ? esc(assetUrl(p.imagen_url, p.nombre_categoria)) : ''}" alt="Vista previa de la imagen" class="w-24 h-20 rounded-lg object-contain bg-white p-1 shrink-0 ${p ? '' : 'hidden'}"><div class="flex-1 min-w-0"><label class="block text-[11px] text-gray-400 mb-1" for="n-url">Pegue el enlace de la imagen (https)</label><input id="n-url" type="url" maxlength="255" placeholder="https://..." autocomplete="off" class="${IC}">${slot('n-url')}<label class="block text-[11px] text-gray-400 mt-2 mb-1" for="n-img">o suba un archivo JPG o PNG (máx. 5 MB)</label><input id="n-img" type="file" accept="image/jpeg,image/png" class="${IC}">${slot('n-img')}</div></div></div>${sel('n-cat', 'Categoría', '<option value="">Seleccione una categoría</option>' + opts.map((c) => `<option value="${c.id_categoria}" ${p && p.id_categoria === c.id_categoria ? 'selected' : ''}>${esc(c.nombre_categoria)}</option>`).join(''))}${inp('n-stock', 'Cantidad (existencias)', 'number', '', 'min="0" max="9999" step="1" inputmode="numeric"')}${inp('n-price', 'Precio (COP)', 'number', '', 'min="0.01" max="99999999.99" step="0.01"')}<div class="mb-3"><label class="block text-xs font-semibold text-gray-300 mb-1" for="n-desc">Descripción</label><textarea id="n-desc" rows="3" maxlength="500" class="${IC}"></textarea>${slot('n-desc')}</div>${errP}<button class="w-full py-3 bg-brand-orange hover:bg-brand-orangeHover rounded-xl font-bold text-sm">${p ? 'Confirmar cambios' : 'Guardar producto'}</button></form>`);
  if (p) { $('n-name').value = p.nombre_producto; $('n-stock').value = p.cantidad_stock; $('n-price').value = p.precio_producto; $('n-desc').value = p.descripcion_producto; }
  // Aviso del precio mínimo de la categoría elegida
  const aviso = document.createElement('p'); aviso.id = 'n-price-min'; aviso.className = 'text-[11px] text-gray-400 mt-1';
  $('n-price').insertAdjacentElement('afterend', aviso);
  const verMin = () => { const c = catSel(); aviso.textContent = c ? `Precio mínimo para ${c.nombre_categoria}: ${money(c.precio_minimo)}` : ''; if (c) $('n-price').min = c.precio_minimo; };
  $('n-cat').addEventListener('change', verMin); verMin();
  // Vista previa: enlace o archivo (solo uno a la vez)
  const prev = $('n-prev'), inicial = prev.getAttribute('src');
  const ver = (src) => { if (src) { prev.src = src; prev.classList.remove('hidden'); } else if (inicial) prev.src = inicial; else prev.classList.add('hidden'); };
  prev.onerror = () => { if ($('n-url').value.trim()) ferr('n-url', 'No se pudo cargar la imagen de ese enlace'); };
  $('n-url').addEventListener('input', () => { const u = $('n-url').value.trim(); if (u) $('n-img').value = ''; ver(/^https:\/\//.test(u) ? u : ''); });
  $('n-img').addEventListener('change', () => { const f = $('n-img').files[0]; if (f) { $('n-url').value = ''; ver(URL.createObjectURL(f)); } else ver(''); });
}
const catSel = () => ADM.categorias.find((c) => String(c.id_categoria) === String(val('n-cat')));
async function saveProd(e, id) {
  e.preventDefault(); clearErrs();
  const btn = e.submitter || e.target.querySelector('button:not([type="button"])');
  const f = $('n-img').files[0];
  if (faltan(['n-name', 'n-cat', 'n-stock', 'n-price', 'n-desc'], 'Campo obligatorio')) return formErr('Debe completar todos los campos obligatorios');
  const stock = Number(val('n-stock'));
  if (!Number.isInteger(stock) || stock < 0) return ferr('n-stock', 'La cantidad no puede ser negativa y debe ser un número entero');
  if (stock > 9999) return ferr('n-stock', 'La cantidad máxima permitida es 9.999 unidades');
  const precio = Number(val('n-price'));
  if (!(precio > 0)) return ferr('n-price', 'El precio debe ser mayor que cero');
  const cat = catSel();
  if (cat && precio < cat.precio_minimo) return ferr('n-price', `El precio mínimo para ${cat.nombre_categoria} es ${money(cat.precio_minimo)}`);
  if (precio > 99999999.99) return ferr('n-price', 'El precio máximo permitido es $99.999.999,99');
  if (Math.abs(precio * 100 - Math.round(precio * 100)) > 1e-6) return ferr('n-price', 'El precio admite máximo 2 decimales');
  const enlace = val('n-url').trim();
  if (f && enlace) return ferr('n-url', 'Use solo una opción: el enlace o el archivo');
  if (!id && !f && !enlace) return ferr('n-url', 'Pegue el enlace de la imagen o suba un archivo JPG o PNG');
  if (enlace && !/^https:\/\/[^\s]+$/.test(enlace)) return ferr('n-url', 'El enlace debe empezar por https:// y no tener espacios');
  if (enlace.length > 255) return ferr('n-url', 'El enlace no puede superar 255 caracteres');
  if (f && !/^image\/(jpeg|png)$/.test(f.type)) return ferr('n-img', 'Formato de imagen no permitido (solo JPG o PNG)');
  if (f && f.size > 5 * 1024 * 1024) return ferr('n-img', 'La imagen supera el tamaño máximo permitido (5 MB)');
  const fd = new FormData();
  fd.append('nombre_producto', val('n-name').trim());
  fd.append('descripcion_producto', val('n-desc').trim());
  fd.append('precio_producto', val('n-price'));
  fd.append('cantidad_stock', val('n-stock'));
  fd.append('id_categoria', val('n-cat'));
  if (f) fd.append('imagen_producto', f);
  if (enlace) fd.append('imagen_enlace', enlace);
  await conCarga(btn, async () => {
    try {
      const r = await api('/admin/productos' + (id ? '/' + id : ''), { method: id ? 'PUT' : 'POST', body: fd });
      closeModal(); toast(r.message); renderAdmin();
    } catch (er) { formErr(er.message); }
  });
}

/* ====================== Categorías (HU 19) ====================== */
async function catHtml() {
  const l = ADM.categorias;
  return `<p class="text-xs text-gray-400 mb-4">Las categorías de la tienda son fijas (Bicicletas, Cascos, Accesorios y Repuestos): se pueden actualizar o inactivar, pero no se crean nuevas.</p><div class="overflow-x-auto bg-gray-900 border border-gray-800 rounded-2xl"><table class="w-full text-sm"><thead class="text-xs text-gray-400 text-left"><tr><th scope="col" class="p-3">Nombre</th><th scope="col">Estado</th><th scope="col" class="p-3">Acciones</th></tr></thead><tbody>${l.map((c) => { const act = c.estado_categoria === 'Activo'; return `<tr class="border-t border-gray-800 ${act ? '' : 'opacity-60'}"><td class="p-3">${esc(c.nombre_categoria)}</td><td>${act ? 'Activa' : 'Inactiva'}</td><td class="p-3"><div class="flex gap-3 text-xs font-bold"><button onclick="openCatForm(${c.id_categoria})" class="text-brand-teal underline">Actualizar</button><button onclick="confirmBox('${act ? '¿Seguro de inactivar esta categoría?' : '¿Seguro de activar esta categoría?'}','${act ? 'Inactivar' : 'Activar'}',()=>estadoCat(${c.id_categoria},'${act ? 'inactivar' : 'activar'}'))" class="underline ${act ? 'text-red-400' : 'text-brand-teal'}">${act ? 'Inactivar' : 'Activar'}</button></div></td></tr>`; }).join('')}${l.length ? '' : '<tr><td colspan="3" class="p-8 text-center text-gray-400">No hay categorías registradas</td></tr>'}</tbody></table></div>`;
}
// Solo se actualizan categorías existentes: no se crean nuevas
function openCatForm(id) {
  const c = ADM.categorias.find((x) => x.id_categoria === id);
  if (!c) return;
  showModal(`<h2 class="text-xl font-black mb-4 pr-10">Actualizar categoría</h2><form onsubmit="saveCat(event,${c.id_categoria})" novalidate>${inp('k-name', 'Nombre de la categoría', 'text', '', 'maxlength="60"')}${errP}<button class="w-full py-3 bg-brand-orange hover:bg-brand-orangeHover rounded-xl font-bold text-sm">Confirmar cambios</button></form>`);
  $('k-name').value = c.nombre_categoria;
}
async function saveCat(e, id) {
  e.preventDefault(); clearErrs();
  const btn = e.submitter || e.target.querySelector('button:not([type="button"])');
  if (faltan(['k-name'], 'El nombre de la categoría es obligatorio')) return;
  await conCarga(btn, async () => {
    try {
      const r = await api('/admin/categorias/' + id, { method: 'PUT', body: { nombre_categoria: val('k-name').trim() } });
      closeModal(); toast(r.message); cargarCategorias(); renderAdmin();
    } catch (er) { ferr('k-name', er.message); }
  });
}
async function estadoCat(id, accion) {
  try { const r = await api(`/admin/categorias/${id}/${accion}`, { method: 'PATCH' }); toast(r.message); cargarCategorias(); }
  catch (e) { toast(e.message, false); }
  renderAdmin();
}

/* ====================== Usuarios (HU 15–18) ====================== */
function setUf(campo, v) { ADM.uf[campo] = v; ADM.pg.users = 0; renderAdmin(); }
async function usersHtml() {
  const r = await api('/admin/usuarios' + qs(ADM.uf)), yo = usuario().id_usuario;
  const filtros = `<div class="flex flex-wrap gap-3 mb-4 items-end"><label class="text-xs text-gray-300 w-full sm:w-auto">Buscar<input value="${esc(ADM.uf.buscar)}" placeholder="Nombre o correo (Enter)" onchange="setUf('buscar',this.value.trim())" class="${FI} w-full sm:w-64"></label><label class="text-xs text-gray-300">Rol<select onchange="setUf('rol',this.value)" class="${FI}"><option value="">Todos</option><option ${ADM.uf.rol === 'Cliente' ? 'selected' : ''}>Cliente</option><option ${ADM.uf.rol === 'Administrador' ? 'selected' : ''}>Administrador</option></select></label><label class="text-xs text-gray-300">Estado<select onchange="setUf('estado',this.value)" class="${FI}"><option value="">Todos</option><option ${ADM.uf.estado === 'Activo' ? 'selected' : ''}>Activo</option><option ${ADM.uf.estado === 'Inactivo' ? 'selected' : ''}>Inactivo</option></select></label></div>`;
  const pg = paginar('users', r.usuarios);
  const filas = pg.vis.map((u) => { const act = u.estado_usuario === 'Activo', soyYo = u.id_usuario === yo; return `<tr class="border-t border-gray-800 ${act ? '' : 'opacity-50'}"><td class="p-3">${esc(u.nombre_usuario)}${soyYo ? ' <span class="text-[10px] text-brand-teal font-bold">(usted)</span>' : ''}</td><td>${esc(u.correo_usuario)}</td><td><select onchange="changeRole(${u.id_usuario},this)" data-actual="${u.rol_usuario}" ${soyYo ? 'disabled' : ''} aria-label="Rol de ${esc(u.nombre_usuario)}" class="bg-gray-800 border border-gray-700 rounded-lg px-2 py-1 text-xs"><option ${u.rol_usuario === 'Cliente' ? 'selected' : ''}>Cliente</option><option ${u.rol_usuario === 'Administrador' ? 'selected' : ''}>Administrador</option></select></td><td>${act ? 'Activa' : 'Inactiva'}</td><td class="p-3">${soyYo ? '<span class="text-xs text-gray-500">—</span>' : `<button onclick="confirmBox('¿${act ? 'Desactivar' : 'Activar'} la cuenta de ${esc(String(u.nombre_usuario).replace(/['"\\]/g, ''))}?','Confirmar',()=>estadoUsr(${u.id_usuario},'${act ? 'Inactivo' : 'Activo'}'))" class="text-xs font-bold ${act ? 'text-red-400' : 'text-brand-teal'}">${act ? 'Desactivar' : 'Activar'}</button>`}</td></tr>`; }).join('');
  const msg = r.usuarios.length ? '' : `<tr><td colspan="5" class="p-8 text-center text-gray-400">${esc(r.mensaje || 'No se encontraron usuarios')}</td></tr>`;
  return filtros + `<div class="overflow-x-auto bg-gray-900 border border-gray-800 rounded-2xl"><table class="w-full text-sm"><thead class="text-xs text-gray-400 text-left"><tr><th scope="col" class="p-3">Nombre</th><th scope="col">Correo</th><th scope="col">Rol</th><th scope="col">Estado</th><th scope="col" class="p-3">Cuenta</th></tr></thead><tbody>${filas}${msg}</tbody></table></div>${pg.nav}`;
}
function changeRole(id, selEl) {
  const nuevo = selEl.value, actual = selEl.dataset.actual;
  selEl.value = actual; // se revierte hasta confirmar
  confirmBox(`¿Asignar el rol ${nuevo} a este usuario?`, 'Confirmar', async () => {
    try { const r = await api(`/admin/usuarios/${id}/rol`, { method: 'PATCH', body: { rol_usuario: nuevo } }); toast(r.message); }
    catch (e) { toast(e.message, false); }
    renderAdmin();
  });
}
async function estadoUsr(id, estado) {
  try { const r = await api(`/admin/usuarios/${id}/estado`, { method: 'PATCH', body: { estado_usuario: estado } }); toast(r.message); }
  catch (e) { toast(e.message, false); }
  renderAdmin();
}
