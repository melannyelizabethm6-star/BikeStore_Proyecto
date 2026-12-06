/* ===== Vista Mis pedidos (HU 06): historial de compras y facturas ===== */
import { useEffect, useState } from 'react';
import { useApp } from '../store';
import { api } from '../lib/api';
import { fecha, money } from '../lib/formato';
import { useAbrirFactura, useAbrirPedido } from '../components/Checkout';
import { Vacio } from '../components/ui';

export default function Pedidos() {
  const { verProductos } = useApp();
  const [estado, setEstado] = useState({ cargando: true });
  const abrirPedido = useAbrirPedido(), abrirFactura = useAbrirFactura();
  useEffect(() => {
    api('/pedidos').then(({ pedidos }) => setEstado({ pedidos })).catch((e) => setEstado({ error: e.message }));
  }, []);

  let cuerpo;
  if (estado.cargando) cuerpo = <p className="text-gray-400 text-sm">Cargando…</p>;
  else if (estado.error) cuerpo = <Vacio txt={estado.error} />;
  else if (!estado.pedidos.length) {
    cuerpo = <Vacio txt="Aún no ha realizado pedidos"><button onClick={verProductos} className="mt-4 px-5 py-2.5 border border-brand-orange text-brand-orange rounded-xl text-sm font-bold">Ir al catálogo</button></Vacio>;
  } else {
    cuerpo = (
      <div className="overflow-x-auto bg-gray-900 border border-gray-800 rounded-2xl">
        <table className="w-full text-sm">
          <thead className="text-xs text-gray-400 text-left"><tr><th scope="col" className="p-3">Pedido</th><th scope="col">Fecha</th><th scope="col">Estado</th><th scope="col" className="text-right">Total</th><th scope="col" className="p-3">Acciones</th></tr></thead>
          <tbody>
            {estado.pedidos.map((p) => (
              <tr key={p.numero_pedido} className="border-t border-gray-800">
                <td className="p-3 font-bold">No. {p.numero_pedido}</td>
                <td>{fecha(p.fecha_pedido)}</td>
                <td><span className="text-xs font-bold px-2 py-1 rounded-md bg-brand-teal text-black">{p.estado_pedido}</span></td>
                <td className="text-right font-bold">{money(p.total)}</td>
                <td className="p-3"><div className="flex gap-3 text-xs font-bold">
                  <button onClick={() => abrirPedido(p.numero_pedido)} className="text-brand-teal underline">Ver detalle</button>
                  <button onClick={() => abrirFactura(p.numero_pedido)} className="text-brand-orange underline">Factura</button>
                </div></td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    );
  }
  return (
    <section id="view-orders" className="view-section max-w-[1600px] mx-auto px-4 sm:px-6 lg:px-8 py-10">
      <h1 className="text-3xl font-extrabold mb-2">Mis pedidos</h1>
      <p className="text-gray-400 text-sm mb-6">Historial de compras y facturas.</p>
      {/* Altura mínima mientras carga para que el pie de página no aparezca de golpe */}
      <div id="orders-body" style={estado.cargando ? { minHeight: Math.round(window.innerHeight * 0.7) } : undefined}>{cuerpo}</div>
    </section>
  );
}
