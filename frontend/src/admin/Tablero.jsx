/* ===== Tablero (HU 11) y alertas de inventario (HU 22) ===== */
import { useEffect, useRef, useState } from 'react';
import { useApp } from '../store';
import { api } from '../lib/api';
import { money } from '../lib/formato';
import { ADM, FiltroBar, GraficoVentas, horaAhora, Kpi, qs, uds, useCargar, validarRango, VacioAdm } from './comun';

const firmaVentas = (t) => `${t.cantidad_pedidos}|${t.total_ventas}|${t.unidades_vendidas}`;
const cargar = async () => {
  const [{ tablero }, { informe }, al] = await Promise.all([api('/admin/tablero' + qs(ADM.df)), api('/admin/informes/ventas' + qs(ADM.df)), api('/admin/alertas')]);
  return { t: tablero, v: informe, al, hora: horaAhora() };
};

const Kpis = ({ t }) => (
  <div className="grid grid-cols-2 lg:grid-cols-3 gap-3 sm:gap-4 mb-6">
    <Kpi l="Ventas totales" v={money(t.total_ventas)} /><Kpi l="Cantidad de pedidos" v={t.cantidad_pedidos} /><Kpi l="Unidades vendidas" v={t.unidades_vendidas} />
    <Kpi l="Productos activos" v={t.productos_activos} /><Kpi l="Categorías activas" v={t.categorias_activas} /><Kpi l="Clientes activos" v={t.clientes_activos} />
  </div>
);

/* Productos más vendidos: ranking compacto (máx. 5 del backend), altura fija */
function TopVendidos({ lista, verInforme }) {
  const mx = Math.max(1, ...lista.map((p) => Number(p.unidades_vendidas)));
  return (
    <div className="dash-panel bg-gray-900 border border-gray-800 rounded-2xl p-4 sm:p-5">
      <div className="flex items-center justify-between gap-2 mb-3"><h3 className="font-bold">Productos más vendidos</h3><button onClick={verInforme} className="text-xs font-bold text-brand-orange hover:underline">Ver informe →</button></div>
      {!lista.length ? <p className="text-sm text-gray-400 py-10 text-center">No hay ventas para los filtros seleccionados</p> : (
        <ol className="space-y-2">{lista.map((p, i) => (
          <li key={p.id_producto ?? i} className="rank-row flex items-center gap-3 p-2.5 rounded-xl bg-gray-800/60">
            <span className={`rank-badge rank-${i + 1} shrink-0 w-8 h-8 rounded-full flex items-center justify-center text-xs font-black`}>{i + 1}</span>
            <div className="min-w-0 flex-1">
              <div className="flex justify-between gap-2 text-xs"><span className="font-bold truncate" title={p.nombre_producto}>{p.nombre_producto}</span><span className="shrink-0 font-bold text-brand-orange">{uds(p.unidades_vendidas)}</span></div>
              <div className="text-[10px] text-gray-400 truncate">{p.nombre_categoria} · {money(p.total_vendido)}</div>
              <div className="h-1.5 bg-gray-800 rounded mt-1"><div className="h-1.5 bg-brand-orange rounded" style={{ width: (Number(p.unidades_vendidas) / mx) * 100 + '%' }} /></div>
            </div>
          </li>))}
        </ol>
      )}
    </div>
  );
}

/* Alertas de inventario (HU 22): resumen + filtro + búsqueda + paginación, sin alargar el tablero */
const AL_POR_PAG = 6;
function Alertas({ al }) {
  const [filtro, setFiltro] = useState('todas');
  const [buscar, setBuscar] = useState('');
  const [pag, setPag] = useState(0);
  const lista = al.alertas;
  if (!lista.length) return <><h3 className="font-bold mb-3">Alertas de inventario</h3><p className="text-sm text-gray-400 py-10 text-center">{al.mensaje || 'No hay alertas de inventario'}</p></>;
  const agot = lista.filter((p) => !p.cantidad_stock).length, bajas = lista.length - agot;
  const b = buscar.trim().toLowerCase();
  const filtrada = lista.filter((p) => (filtro === 'todas' || (filtro === 'agotado' ? !p.cantidad_stock : p.cantidad_stock > 0)) && (!b || p.nombre_producto.toLowerCase().includes(b)));
  const paginas = Math.max(1, Math.ceil(filtrada.length / AL_POR_PAG));
  const p0 = Math.min(pag, paginas - 1), ini = p0 * AL_POR_PAG, vis = filtrada.slice(ini, ini + AL_POR_PAG);
  const chip = (k, l, n, cls) => (
    <button onClick={() => { setFiltro(k); setPag(0); }} aria-pressed={filtro === k} className={`al-chip ${cls} ${filtro === k ? 'is-on' : ''} flex-1 min-w-0 rounded-xl px-3 py-2 text-left`}>
      <div className="text-lg font-black leading-none">{n}</div><div className="text-[10px] font-bold uppercase truncate">{l}</div>
    </button>
  );
  return <>
    <div className="flex items-center justify-between gap-2 mb-3"><h3 className="font-bold">Alertas de inventario</h3><span className="text-[10px] text-gray-400">Umbral: {al.umbral_existencias_bajas} uds</span></div>
    <div className="flex gap-2 mb-3">{chip('todas', 'Todas', lista.length, 'al-all')}{chip('agotado', 'Agotados', agot, 'al-out')}{chip('bajo', 'Existencias bajas', bajas, 'al-low')}</div>
    <label className="sr-only" htmlFor="al-q">Buscar producto en alertas</label>
    <input id="al-q" type="search" value={buscar} onChange={(e) => { setBuscar(e.target.value); setPag(0); }} placeholder="Buscar producto…" className="w-full mb-2 bg-gray-950 border border-gray-800 rounded-xl px-3 py-2 text-xs" />
    <ul className="min-h-[17rem]">
      {vis.length ? vis.map((p) => (
        <li key={p.id_producto} className="flex items-center gap-3 py-2 border-t border-gray-800 first:border-t-0">
          <span className={`shrink-0 w-9 text-center text-sm font-black ${p.cantidad_stock ? 'text-yellow-400' : 'text-red-400'}`}>{p.cantidad_stock}</span>
          <div className="min-w-0 flex-1"><div className="text-xs font-semibold truncate" title={p.nombre_producto}>{p.nombre_producto}</div><div className="text-[10px] text-gray-400 truncate">{p.nombre_categoria}</div></div>
          <span className={`shrink-0 text-[10px] font-bold px-2 py-0.5 rounded-md ${p.cantidad_stock ? 'bg-yellow-500 text-black' : 'bg-red-600 text-white'}`}>{p.cantidad_stock ? 'Bajo' : 'Agotado'}</span>
        </li>)) : <li className="text-xs text-gray-400 py-6 text-center">Sin resultados</li>}
    </ul>
    <div className="flex items-center justify-between gap-2 pt-3 border-t border-gray-800 text-xs">
      <button onClick={() => setPag(p0 - 1)} disabled={p0 === 0} className="px-3 py-1.5 rounded-lg bg-gray-800 hover:bg-gray-700 font-bold disabled:opacity-40">‹ Anterior</button>
      <span className="text-gray-400">{filtrada.length ? `${ini + 1}–${ini + vis.length} de ${filtrada.length}` : '0 de 0'}</span>
      <button onClick={() => setPag(p0 + 1)} disabled={p0 >= paginas - 1} className="px-3 py-1.5 rounded-lg bg-gray-800 hover:bg-gray-700 font-bold disabled:opacity-40">Siguiente ›</button>
    </div>
  </>;
}

export default function Tablero({ recargar, goTab, listo }) {
  const { toast } = useApp();
  const [s, setS] = useCargar(cargar, listo);
  const [form, setForm] = useState({ ...ADM.df });
  const [error, setError] = useState('');
  const [nuevo, setNuevo] = useState(false);
  const firma = useRef('');

  /* El gráfico se actualiza solo cuando hay una compra nueva: cada 10 s se consulta el tablero
     y solo si cambió (pedidos, ventas o unidades) se vuelve a dibujar. No se guarda nada nuevo en la BD. */
  useEffect(() => {
    if (!s.d) return undefined;
    firma.current = firmaVentas(s.d.t);
    const timer = setInterval(async () => {
      if (document.hidden) return;
      try {
        const { tablero: t } = await api('/admin/tablero' + qs(ADM.df));
        if (firmaVentas(t) === firma.current) return;
        const [{ informe: v }, al] = await Promise.all([api('/admin/informes/ventas' + qs(ADM.df)), api('/admin/alertas')]);
        firma.current = firmaVentas(t);
        setS({ d: { t, v, al, hora: horaAhora() } }); setNuevo(true);
        toast('Nueva compra registrada: tablero actualizado');
      } catch (e) { /* se reintenta en la siguiente vuelta */ }
    }, 10000);
    return () => clearInterval(timer);
  }, [!!s.d]); // eslint-disable-line react-hooks/exhaustive-deps

  const aplicar = () => { const e = validarRango(form); setError(e); if (e) return; Object.assign(ADM.df, form); recargar(); };
  const limpiar = () => { ADM.df = { fecha_inicio: '', fecha_fin: '', id_categoria: '' }; recargar(); };
  if (s.cargando) return <p className="text-gray-400 text-sm">Cargando…</p>;
  if (s.error) return <VacioAdm t={s.error} />;
  const { t, v, al, hora } = s.d;
  return <>
    <FiltroBar pref="df" f={form} setF={setForm} error={error} aplicar={aplicar} limpiar={limpiar} />
    <div id="dash-kpis"><Kpis t={t} /></div>
    <div id="dash-chart" className="mb-6"><GraficoVentas key={hora} v={v} f={ADM.df} nuevo={nuevo} hora={hora} /></div>
    <div className="grid lg:grid-cols-2 gap-6">
      <div id="dash-top"><TopVendidos lista={t.productos_mas_vendidos} verInforme={() => { ADM.ir.sub = 'top'; goTab('rep'); }} /></div>
      <div id="al-box" className="dash-panel bg-gray-900 border border-gray-800 rounded-2xl p-4 sm:p-5"><Alertas al={al} /></div>
    </div>
  </>;
}
