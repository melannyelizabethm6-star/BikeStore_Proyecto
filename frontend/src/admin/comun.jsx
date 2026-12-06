/* ===== Panel de administración: piezas comunes (filtros, tablas, indicadores, gráfico, paginación) ===== */
import { useEffect, useState } from 'react';
import { api } from '../lib/api';
import { money } from '../lib/formato';
import { FI } from '../components/ui';

/* Filtros que se conservan al cambiar de pestaña o de vista (como antes) */
export const ADM = {
  tab: 'dash',
  df: { fecha_inicio: '', fecha_fin: '', id_categoria: '' },                // tablero
  ir: { sub: 'ventas', fecha_inicio: '', fecha_fin: '', id_categoria: '' },  // informes
  pf: { buscar: '', categoria: '', estado: '' },                             // productos
  uf: { buscar: '', rol: '', estado: '' },                                   // usuarios
  pg: { prod: 0, users: 0 },
  categorias: []
};
export async function cargarCategoriasAdmin() {
  try { ADM.categorias = (await api('/admin/categorias')).categorias; } catch (e) { ADM.categorias = []; }
  return ADM.categorias;
}

export const qs = (o) => { const q = new URLSearchParams(); Object.entries(o).forEach(([k, v]) => { if (v !== '' && v != null) q.set(k, v); }); const s = q.toString(); return s ? '?' + s : ''; };
export const soloFiltros = (f) => ({ fecha_inicio: f.fecha_inicio, fecha_fin: f.fecha_fin, id_categoria: f.id_categoria });
export const uds = (v) => v + ' uds';

/** Carga datos al abrir un panel; listo() avisa al panel de administración que ya puede soltar la altura reservada */
export function useCargar(fn, listo) {
  const [s, setS] = useState({ cargando: true });
  useEffect(() => {
    let vivo = true;
    fn().then((d) => { if (vivo) setS({ d }); }).catch((e) => { if (vivo) setS({ error: e.message }); }).finally(() => { if (vivo && listo) listo(); });
    return () => { vivo = false; };
  }, []); // eslint-disable-line react-hooks/exhaustive-deps
  return [s, setS];
}

export const Box = ({ h, children }) => <div className="bg-gray-900 border border-gray-800 rounded-2xl p-5"><h3 className="font-bold mb-3">{h}</h3>{children}</div>;
export const Kpi = ({ l, v }) => <div className="bg-gray-900 border border-gray-800 rounded-2xl p-5"><div className="text-xs text-gray-400">{l}</div><div className="text-2xl font-black mt-1">{v}</div></div>;
export const VacioAdm = ({ t }) => <p className="py-12 text-center text-gray-400">{t}</p>;
export function Bars({ rows, unit }) {
  const mx = Math.max(1, ...rows.map((r) => Number(r[1])));
  return rows.map(([l, v], k) => (
    <div key={k} className="mb-2">
      <div className="flex justify-between text-xs mb-1 gap-2"><span>{l}</span><span>{unit(v)}</span></div>
      <div className="h-2 bg-gray-800 rounded"><div className="h-2 bg-brand-orange rounded" style={{ width: (Number(v) / mx) * 100 + '%' }} /></div>
    </div>
  ));
}
export const Tbl = ({ head, rows }) => (
  <div className="overflow-x-auto max-h-96 custom-scrollbar">
    <table className="w-full text-xs">
      <thead className="text-gray-400 text-left sticky top-0 bg-gray-900"><tr>{head.map((h) => <th key={h} scope="col" className="p-2">{h}</th>)}</tr></thead>
      <tbody>{rows.map((r, i) => <tr key={i} className="border-t border-gray-800">{r.map((c, j) => <td key={j} className="p-2">{c}</td>)}</tr>)}</tbody>
    </table>
  </div>
);
export const OptCategorias = ({ todas = true }) => <>
  {todas && <option value="">Todas</option>}
  {ADM.categorias.map((c) => <option key={c.id_categoria} value={c.id_categoria}>{c.nombre_categoria}{c.estado_categoria === 'Inactivo' ? ' (inactiva)' : ''}</option>)}
</>;

/* --- Barra de filtros fecha / categoría (tablero e informes). f = valores en pantalla --- */
export function validarRango(f) { return f.fecha_inicio && f.fecha_fin && f.fecha_inicio > f.fecha_fin ? 'La fecha inicial no puede ser mayor que la fecha final' : ''; }
export function FiltroBar({ pref, f, setF, error, aplicar, limpiar }) {
  const campo = (k) => (e) => setF({ ...f, [k]: e.target.value });
  return <>
    <div className="flex flex-wrap items-end gap-3 mb-2 p-4 bg-gray-900 border border-gray-800 rounded-2xl">
      <label className="text-xs text-gray-300" htmlFor={pref + '-from'}>Fecha inicial<input id={pref + '-from'} type="date" value={f.fecha_inicio} onChange={campo('fecha_inicio')} className={FI} /></label>
      <label className="text-xs text-gray-300" htmlFor={pref + '-to'}>Fecha final<input id={pref + '-to'} type="date" value={f.fecha_fin} onChange={campo('fecha_fin')} className={FI} /></label>
      <label className="text-xs text-gray-300" htmlFor={pref + '-cat'}>Categoría<select id={pref + '-cat'} value={f.id_categoria} onChange={campo('id_categoria')} className={FI}><OptCategorias /></select></label>
      <button onClick={aplicar} className="px-4 py-2 bg-brand-orange hover:bg-brand-orangeHover text-xs font-bold rounded-xl">Aplicar filtro</button>
      <button onClick={limpiar} className="px-4 py-2 border border-gray-700 hover:bg-gray-800 text-xs font-bold rounded-xl">Limpiar filtro</button>
    </div>
    <p id={pref + '-err'} role="alert" className="field-err mb-4">{error}</p>
  </>;
}

/* --- Paginación de tablas del panel (productos y usuarios): 20 filas por página --- */
const POR_PAG = 20;
export function paginar(clave, lista, cambiar) {
  const paginas = Math.max(1, Math.ceil(lista.length / POR_PAG));
  ADM.pg[clave] = Math.min(ADM.pg[clave], paginas - 1);
  const ini = ADM.pg[clave] * POR_PAG, vis = lista.slice(ini, ini + POR_PAG);
  const ir = (d) => { ADM.pg[clave] += d; cambiar(); document.getElementById('admin-body')?.scrollIntoView({ block: 'start', behavior: 'smooth' }); };
  const nav = lista.length <= POR_PAG ? null : (
    <div className="flex flex-wrap items-center justify-between gap-2 mt-3 text-xs">
      <button onClick={() => ir(-1)} disabled={ADM.pg[clave] === 0} className="px-3 py-2 rounded-lg bg-gray-800 hover:bg-gray-700 font-bold disabled:opacity-40">‹ Anterior</button>
      <span className="text-gray-400">{ini + 1}–{ini + vis.length} de {lista.length} · página {ADM.pg[clave] + 1} de {paginas}</span>
      <button onClick={() => ir(1)} disabled={ADM.pg[clave] >= paginas - 1} className="px-3 py-2 rounded-lg bg-gray-800 hover:bg-gray-700 font-bold disabled:opacity-40">Siguiente ›</button>
    </div>
  );
  return { vis, nav };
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
  const ini = f.fecha_inicio || (porDia.length ? String(porDia[0].fecha).slice(0, 10) : fin);
  const d0 = new Date(ini + 'T00:00:00'), d1 = new Date(fin + 'T00:00:00');
  if ((d1 - d0) / 864e5 < 6 && !f.fecha_inicio) d0.setTime(d1.getTime() - 6 * 864e5);
  const out = [];
  for (let d = new Date(d0); d <= d1 && out.length < 400; d.setDate(d.getDate() + 1)) {
    const k = diaIso(d), x = mapa[k];
    out.push({ fecha: k, ventas: x ? Number(x.ventas) : 0, pedidos: x ? Number(x.pedidos) : 0 });
  }
  return out;
}
function LineaSvg({ serie }) {
  const W = 760, H = 260, L = 64, R = 18, T = 16, B = 34, w = W - L - R, h = H - T - B;
  const mxv = Math.max(...serie.map((p) => p.ventas));
  const paso = mxv ? Math.pow(10, Math.floor(Math.log10(mxv))) : 1;
  const tope = mxv ? Math.ceil(mxv / paso) * paso : 100000;
  const X = (i) => L + (serie.length === 1 ? w / 2 : (i * w) / (serie.length - 1));
  const Y = (v) => T + h - (v / tope) * h;
  const pts = serie.map((p, i) => `${X(i).toFixed(1)},${Y(p.ventas).toFixed(1)}`).join(' ');
  const cada = Math.max(1, Math.ceil(serie.length / 8));
  return (
    <svg viewBox={`0 0 ${W} ${H}`} className="w-full h-auto" role="img" aria-label="Gráfico lineal de ventas por día">
      <defs><linearGradient id="ch-area" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor="#8CC63F" stopOpacity=".35" /><stop offset="1" stopColor="#8CC63F" stopOpacity="0" /></linearGradient></defs>
      {[0, 1, 2, 3, 4].map((k) => { const v = (tope * k) / 4, y = Y(v).toFixed(1); return <g key={k}><line x1={L} x2={W - R} y1={y} y2={y} className="ch-grid" /><text x={L - 8} y={y} dy="4" textAnchor="end" className="ch-txt">{moneyCorto(v)}</text></g>; })}
      <polygon points={`${X(0).toFixed(1)},${T + h} ${pts} ${X(serie.length - 1).toFixed(1)},${T + h}`} fill="url(#ch-area)" />
      <polyline points={pts} className="ch-line" />
      {serie.map((p, i) => <circle key={'c' + i} cx={X(i).toFixed(1)} cy={Y(p.ventas).toFixed(1)} r={p.pedidos ? 4.5 : 2.5} className={p.pedidos ? 'ch-dot' : 'ch-dot0'}><title>{`${diaCorto(p.fecha)}: ${money(p.ventas)} (${p.pedidos} ${p.pedidos === 1 ? 'pedido' : 'pedidos'})`}</title></circle>)}
      {serie.map((p, i) => ((i % cada === 0 || i === serie.length - 1) && !(i !== serie.length - 1 && serie.length - 1 - i < cada / 2)
        ? <text key={'t' + i} x={X(i).toFixed(1)} y={H - 10} textAnchor="middle" className="ch-txt">{diaCorto(p.fecha)}</text> : null))}
    </svg>
  );
}
export function GraficoVentas({ v, f, nuevo = false, vivo = true, hora }) {
  const serie = serieDias(v.ventas_por_dia || [], f);
  const conVentas = serie.filter((p) => p.pedidos).length;
  return (
    <div className={'dash-panel bg-gray-900 border border-gray-800 rounded-2xl p-4 sm:p-5 ' + (nuevo ? 'ch-flash' : '')}>
      <div className="flex flex-wrap items-start justify-between gap-2 mb-2">
        <div><h3 className="font-bold">Gráfico lineal de ventas por día</h3><p className="text-[11px] text-gray-400">Valor vendido cada día (pedidos pagados). Pase el mouse sobre un punto para ver el detalle.</p></div>
        {vivo && <span className="ch-live text-[11px] font-bold"><span className="ch-pulse" aria-hidden="true" />Se actualiza solo con cada compra · {hora}</span>}
      </div>
      {conVentas ? <LineaSvg serie={serie} /> : <p className="text-sm text-gray-400 py-16 text-center">No hay ventas para los filtros seleccionados</p>}
      <div className="flex flex-wrap gap-x-6 gap-y-1 text-xs text-gray-400 mt-2">
        <span>Total del periodo: <b className="ch-val">{money(v.total_ventas || 0)}</b></span>
        <span>Pedidos: <b className="ch-val">{v.cantidad_pedidos || 0}</b></span>
        <span>Días con ventas: <b className="ch-val">{conVentas} de {serie.length}</b></span>
      </div>
    </div>
  );
}
export const horaAhora = () => new Date().toLocaleTimeString('es-CO', { hour: '2-digit', minute: '2-digit', second: '2-digit' });
