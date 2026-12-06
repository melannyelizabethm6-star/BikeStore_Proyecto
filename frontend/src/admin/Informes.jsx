/* ===== Informes (HU 12–14): ventas, productos más vendidos y pedidos, con exportación a Excel y PDF ===== */
import { useState } from 'react';
import { useApp } from '../store';
import { api } from '../lib/api';
import { descargarBlob, fecha, money } from '../lib/formato';
import { BusyButton, useBusy } from '../components/ui';
import { ADM, Bars, Box, FiltroBar, GraficoVentas, Kpi, qs, soloFiltros, Tbl, uds, useCargar, validarRango, VacioAdm } from './comun';

const TIPOS = { ventas: 'ventas', top: 'productos-mas-vendidos', pedidos: 'pedidos' };
const SUBS = [['ventas', 'Ventas'], ['top', 'Productos más vendidos'], ['pedidos', 'Pedidos']];

export default function Informes({ recargar, listo }) {
  const { toast } = useApp();
  const sub = ADM.ir.sub, f = soloFiltros(ADM.ir);
  const [s] = useCargar(() => api(`/admin/informes/${TIPOS[sub]}` + qs(f)).then((r) => r.informe), listo);
  const [form, setForm] = useState(soloFiltros(ADM.ir));
  const [error, setError] = useState('');
  const [busyX, runX] = useBusy();
  const [busyP, runP] = useBusy();

  const aplicar = () => { const e = validarRango(form); setError(e); if (e) return; Object.assign(ADM.ir, form); recargar(); };
  const limpiar = () => { Object.assign(ADM.ir, { fecha_inicio: '', fecha_fin: '', id_categoria: '' }); recargar(); };
  // Se exporta con las fechas que están en pantalla; si el rango es inválido no se genera archivo
  const exportar = (formato, run) => {
    const e = validarRango(form); setError(e); if (e) return;
    Object.assign(ADM.ir, form);
    run(async () => {
      try {
        const r = await api('/admin/informes/exportar' + qs({ tipo: TIPOS[ADM.ir.sub], formato, ...soloFiltros(ADM.ir) }), { raw: true });
        descargarBlob(r);
        toast('Archivo generado: ' + r.nombre);
      } catch (er) { toast(er.message || 'No fue posible generar el archivo, intente nuevamente', false); }
    });
  };

  let cuerpo = null;
  if (s.cargando) cuerpo = <p className="text-gray-400 text-sm">Cargando…</p>;
  else if (s.error) cuerpo = <VacioAdm t={s.error} />;
  else if (sub === 'ventas') {
    const r = s.d;
    cuerpo = r.cantidad_pedidos ? <>
      <div className="grid sm:grid-cols-3 gap-4 mb-6"><Kpi l="Total ventas" v={money(r.total_ventas)} /><Kpi l="Pedidos" v={r.cantidad_pedidos} /><Kpi l="Unidades vendidas" v={r.unidades_vendidas} /></div>
      <div><Box h="Ventas por día"><Tbl head={['Fecha', 'Pedidos', 'Ventas']} rows={r.ventas_por_dia.map((d) => [d.fecha, d.pedidos, money(d.ventas)])} /></Box></div>
      <div className="mt-6"><GraficoVentas v={r} f={f} vivo={false} /></div>
    </> : <VacioAdm t={r.mensaje} />;
  } else if (sub === 'top') {
    const r = s.d;
    cuerpo = r.productos.length ? (
      <div className="grid lg:grid-cols-2 gap-6">
        <Box h="Productos más vendidos"><Tbl head={['Producto', 'Categoría', 'Unidades', 'Total vendido']} rows={r.productos.map((p) => [p.nombre_producto, p.nombre_categoria, p.unidades_vendidas, money(p.total_vendido)])} /></Box>
        <Box h="Gráfico de barras: unidades vendidas"><Bars rows={r.productos.map((p) => [p.nombre_producto, p.unidades_vendidas])} unit={uds} /></Box>
      </div>
    ) : <VacioAdm t={r.mensaje} />;
  } else {
    const r = s.d;
    cuerpo = r.pedidos.length ? <>
      <div className="grid sm:grid-cols-3 gap-4 mb-6"><Kpi l="Cantidad de pedidos" v={r.cantidad_pedidos} /></div>
      <Box h="Pedidos"><Tbl head={['Pedido', 'Fecha', 'Cliente', 'Método de pago', 'Total']} rows={r.pedidos.map((p) => [p.numero_pedido, fecha(p.fecha_pedido), p.cliente, p.metodo_pago, money(p.total)])} /></Box>
    </> : <VacioAdm t={r.mensaje} />;
  }

  return <>
    <div className="flex flex-wrap items-center justify-between gap-3 mb-4">
      <div className="flex flex-wrap gap-2">
        {SUBS.map(([k, l]) => <button key={k} onClick={() => { ADM.ir.sub = k; recargar(); }} aria-pressed={sub === k} className={'px-3 py-2 rounded-lg text-xs font-bold ' + (sub === k ? 'bg-gray-900 text-white ring-2 ring-inset ring-brand-teal' : 'bg-gray-800 text-gray-400 hover:bg-gray-700')}>{l}</button>)}
      </div>
      <div className="flex gap-2">
        <BusyButton busy={busyX} onClick={() => exportar('excel', runX)} className="px-4 py-2 bg-brand-teal text-black text-xs font-bold rounded-xl">Exportar a Excel</BusyButton>
        <BusyButton busy={busyP} onClick={() => exportar('pdf', runP)} className="px-4 py-2 border border-gray-700 hover:bg-gray-800 text-xs font-bold rounded-xl">Exportar a PDF</BusyButton>
      </div>
    </div>
    <FiltroBar pref="ir" f={form} setF={setForm} error={error} aplicar={aplicar} limpiar={limpiar} />
    {cuerpo}
  </>;
}
