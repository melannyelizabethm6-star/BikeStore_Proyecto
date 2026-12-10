/* ===== Pago simulado y pedido (HU 06), detalle del pedido y factura ===== */
import { useApp } from '../store';
import { api } from '../lib/api';
import { descargarBlob, errorTarjeta, errorTexto, fecha, money, numFactura } from '../lib/formato';
import { BusyButton, Field, FormErr, SelectField, useBusy, useForm } from './ui';

const soloDigitos = (x) => x.replace(/\D/g, '');
// Campos que pide cada método: los define el backend (GET /pedidos/resumen → campos_requeridos)
const CAMPO_UI = {
  numero_tarjeta: { label: 'Número de tarjeta', ph: '4111 1111 1111 1111', help: 'Entre 12 y 19 dígitos (American Express: 15).', props: { inputMode: 'numeric', maxLength: 23, autoComplete: 'off' }, fmt: (x) => soloDigitos(x).slice(0, 19).replace(/(\d{4})(?=\d)/g, '$1 ') },
  nombre_titular: { label: 'Nombre del titular (como aparece en la tarjeta)', props: { autoComplete: 'cc-name', maxLength: 100 } },
  fecha_vencimiento: { label: 'Vencimiento (MM/AA)', ph: '08/28', props: { inputMode: 'numeric', maxLength: 5, autoComplete: 'off' }, fmt: (x) => { const d = soloDigitos(x).slice(0, 4); return d.length > 2 ? d.slice(0, 2) + '/' + d.slice(2) : d; } },
  codigo_seguridad: { label: 'Código de seguridad (CVV)', type: 'password', help: '3 dígitos, al respaldo de la tarjeta. En American Express son 4, al frente.', props: { inputMode: 'numeric', maxLength: 4, autoComplete: 'off' }, fmt: soloDigitos },
  numero_celular: { label: 'Celular asociado a Nequi', type: 'tel', ph: '3001234567', help: '10 dígitos; empieza por 3.', props: { inputMode: 'numeric', maxLength: 10 }, fmt: soloDigitos }
};

const TablaItems = ({ items, unitario = 'Precio unitario' }) => (
  <div className="overflow-x-auto">
    <table className="w-full text-xs mb-2">
      <thead className="text-gray-400 text-left"><tr><th scope="col" className="py-1">Producto</th><th scope="col">Cant.</th><th scope="col" className="text-right">{unitario}</th><th scope="col" className="text-right">Subtotal</th></tr></thead>
      <tbody>{items.map((i) => <tr key={i.id_producto} className="border-t border-gray-800"><td className="py-1.5 pr-2">{i.nombre_producto}</td><td>{i.cantidad}</td><td className="text-right">{money(i.precio_unitario)}</td><td className="text-right">{money(i.subtotal)}</td></tr>)}</tbody>
    </table>
  </div>
);

export default function Checkout({ r }) {
  const { showModal, openLegal, cargarCarrito } = useApp();
  const metodos = r.metodos_pago;
  const f = useForm({});
  const { v, set, err, fail, faltan, limpiar } = f;
  const [busy, run] = useBusy();
  const m = metodos.find((x) => String(x.id_metodo_pago) === String(v['c-met'] || ''));

  async function pagar(e) {
    e.preventDefault(); limpiar();
    if (!m) {
      const errs = { 'c-met': 'Seleccione un método de pago' };
      if (!String(v['c-addr'] || '').trim()) errs['c-addr'] = 'Por favor complete todos los datos requeridos para continuar';
      f.setErr(errs); f.setFormErr('Por favor seleccione un método de pago');
      document.getElementById(errs['c-addr'] ? 'c-addr' : 'c-met')?.focus();
      return;
    }
    if (faltan(['c-addr', ...m.campos_requeridos.map((c) => 'p-' + c)], 'Campo obligatorio')) { f.setFormErr('Por favor complete todos los datos requeridos para continuar'); return; }
    const eDir = errorTexto(v['c-addr'], 'direccion');
    if (eDir) { fail('c-addr', eDir); return; }
    if (m.campos_requeridos.includes('numero_tarjeta')) {
      const e2 = errorTarjeta(v['p-numero_tarjeta'], v['p-fecha_vencimiento'], v['p-codigo_seguridad'], v['p-nombre_titular']);
      if (e2) { fail(e2[0], e2[1]); return; }
    }
    const body = { id_metodo_pago: m.id_metodo_pago, direccion_envio: v['c-addr'].trim() };
    m.campos_requeridos.forEach((c) => (body[c] = String(v['p-' + c]).trim()));
    await run(async () => {
      try {
        const { pedido: o } = await api('/pedidos/pagar', { method: 'POST', body });
        await cargarCarrito();
        showModal(<PagoExitoso o={o} />);
      } catch (er) {
        f.setFormErr(er.message);
        if (er.status === 409) cargarCarrito();
      }
    });
  }

  return (
    <>
      <h2 id="modal-title" className="text-xl font-black mb-4 pr-10">Resumen del pedido</h2>
      <TablaItems items={r.items} unitario="Valor unitario" />
      <div className="flex justify-between font-black text-lg pt-2 mb-5 border-t border-gray-800"><span>Total a pagar</span><span className="text-brand-orange">{money(r.total_a_pagar)}</span></div>
      <h3 className="font-bold text-sm mb-1">Envío y pago (simulado)</h3>
      <p className="text-[11px] text-gray-400 mb-3">Pago de prueba: no se cobra dinero ni se guardan los datos de pago.</p>
      <form onSubmit={pagar} noValidate>
        <Field id="c-addr" label="Dirección de envío" placeholder="Calle 10 #5-20, Palmira" value={v['c-addr']} onChange={set('c-addr')} error={err['c-addr']} autoComplete="street-address" maxLength={200} />
        <SelectField id="c-met" label="Método de pago" value={v['c-met']} error={err['c-met']} onChange={(e) => { limpiar(); f.setV((o) => ({ 'c-addr': o['c-addr'], 'c-met': e.target.value })); }}>
          <option value="">Seleccione un método de pago</option>
          {metodos.map((x) => <option key={x.id_metodo_pago} value={x.id_metodo_pago}>{x.nombre_metodo}</option>)}
        </SelectField>
        <div id="c-box">
          {m && m.campos_requeridos.map((c) => {
            const ui = CAMPO_UI[c] || { label: c.replace(/_/g, ' ') }, id = 'p-' + c;
            return <Field key={id} id={id} label={ui.label} type={ui.type || 'text'} placeholder={ui.ph || ''} help={ui.help} value={v[id]} error={err[id]} {...(ui.props || {})}
              onChange={(e) => { const x = ui.fmt ? ui.fmt(e.target.value) : e.target.value; f.setV((o) => ({ ...o, [id]: x })); }} />;
          })}
        </div>
        <FormErr msg={f.formErr} />
        <p className="text-[11px] text-gray-400 mb-3">Al pagar acepta los <button type="button" onClick={() => openLegal('terminos')} className="text-brand-teal underline">Términos y condiciones</button>. Tiene derecho de retracto dentro de los 5 días hábiles siguientes a la entrega (art. 47, Ley 1480 de 2011).</p>
        <BusyButton busy={busy} className="w-full py-3 bg-brand-teal hover:bg-brand-tealHover text-black font-extrabold rounded-xl text-sm">Pagar {money(r.total_a_pagar)}</BusyButton>
      </form>
    </>
  );
}

function PagoExitoso({ o }) {
  const { closeModal, verProductos } = useApp();
  const abrirFactura = useAbrirFactura();
  return (
    <div className="text-center py-2">
      <div className="text-5xl mb-3" aria-hidden="true">✅</div>
      <h2 id="modal-title" className="text-xl font-black">¡Pago exitoso!</h2>
      <p className="text-sm text-gray-300 mt-3">{o.mensaje || 'Pago aprobado'}<br />Pedido No. <b>{o.numero_pedido}</b> · Factura <b>{numFactura(o.numero_pedido)}</b><br />Estado: {o.estado_pedido} · Método: {o.metodo_pago}<br />Total pagado: <b className="text-brand-orange">{money(o.total)}</b></p>
      <p className="text-xs text-gray-400 mt-2">Envío a: {o.direccion_envio}</p>
      <div className="flex flex-col sm:flex-row gap-3 mt-5">
        <button onClick={() => abrirFactura(o.numero_pedido)} className="flex-1 py-3 border border-gray-700 hover:bg-gray-800 rounded-xl font-bold text-sm">Ver factura</button>
        <button onClick={() => { closeModal(); verProductos(); }} className="flex-1 py-3 bg-brand-orange hover:bg-brand-orangeHover rounded-xl font-bold text-sm">Seguir comprando</button>
      </div>
    </div>
  );
}

/* --- Detalle del pedido y factura (se abren desde Mis pedidos y desde el pago exitoso) --- */
export function useAbrirFactura() {
  const { showModal, toast } = useApp();
  return async (n) => {
    try { const { factura } = await api(`/pedidos/${n}/factura`); showModal(<Factura f={factura} />, 'max-w-2xl'); }
    catch (e) { toast(e.message, false); }
  };
}
export function useAbrirPedido() {
  const { showModal, toast } = useApp();
  return async (n) => {
    try { const { pedido } = await api('/pedidos/' + n); showModal(<DetallePedido p={pedido} />, 'max-w-2xl'); }
    catch (e) { toast(e.message, false); }
  };
}

function DetallePedido({ p }) {
  const abrirFactura = useAbrirFactura();
  return (
    <>
      <h2 id="modal-title" className="text-xl font-black mb-1 pr-10">Pedido No. {p.numero_pedido}</h2>
      <p className="text-xs text-gray-400 mb-4">{fecha(p.fecha_pedido)} · {p.estado_pedido} · {p.metodo_pago}</p>
      <p className="text-sm mb-3"><b>Dirección de envío:</b> {p.direccion_envio}</p>
      <TablaItems items={p.items} />
      <div className="flex justify-between font-black text-lg pt-2 border-t border-gray-800"><span>Total</span><span className="text-brand-orange">{money(p.total)}</span></div>
      <button onClick={() => abrirFactura(p.numero_pedido)} className="w-full mt-5 py-3 bg-brand-orange hover:bg-brand-orangeHover rounded-xl font-bold text-sm">Ver factura</button>
    </>
  );
}

function Factura({ f }) {
  const { closeModal, toast } = useApp();
  const [busy, run] = useBusy();
  const descargar = () => run(async () => {
    try { const r = await api(`/pedidos/${f.numero_pedido}/factura/pdf`, { raw: true }); descargarBlob({ blob: r.blob, nombre: `factura-${numFactura(f.numero_pedido)}.pdf` }); }
    catch (e) { toast(e.message || 'No fue posible generar la factura. Inténtelo de nuevo', false); }
  });
  return (
    <>
      <h2 id="modal-title" className="text-xl font-black mb-3 pr-10">Factura {f.numero_factura}</h2>
      <div className="text-sm space-y-0.5 mb-4">
        <p><b>Pedido No.:</b> {f.numero_pedido}</p>
        <p><b>Fecha:</b> {fecha(f.fecha)}</p>
        <p><b>Cliente:</b> {f.cliente.nombre_usuario} ({f.cliente.correo_usuario})</p>
        <p><b>Dirección de envío:</b> {f.direccion_envio}</p>
        <p><b>Método de pago:</b> {f.metodo_pago}</p>
      </div>
      <TablaItems items={f.items} />
      <div className="flex justify-between font-black text-lg pt-2 border-t border-gray-800"><span>Total</span><span className="text-brand-orange">{money(f.total)}</span></div>
      <div className="flex flex-col sm:flex-row gap-3 mt-5">
        <BusyButton busy={busy} onClick={descargar} className="flex-1 py-3 bg-brand-orange hover:bg-brand-orangeHover rounded-xl font-bold text-sm">Descargar factura (PDF)</BusyButton>
        <button onClick={closeModal} className="flex-1 py-3 border border-gray-700 hover:bg-gray-800 rounded-xl font-bold text-sm">Cerrar</button>
      </div>
    </>
  );
}
