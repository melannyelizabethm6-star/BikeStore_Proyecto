/* ===== Carrito lateral (HU 05): cantidades, precio unitario, subtotal y total ===== */
import { ArrowRight, Lock, X } from 'lucide-react';
import { useApp } from '../store';
import { assetUrl, catDe } from '../lib/api';
import { money } from '../lib/formato';
import { useFocusTrap } from './ui';

export default function Carrito() {
  const { cart, setCartOpen, updateCartQty, removeItem, checkoutCart, verProductos, user, esAdmin } = useApp();
  const ref = useFocusTrap(true, 'button');
  const n = cart.items.reduce((s, i) => s + i.cantidad, 0);
  const cerrar = () => setCartOpen(false);
  return (
    <div id="cart-drawer" ref={ref} className="fixed inset-0 z-50 overflow-hidden" role="dialog" aria-modal="true" aria-label="Carrito de compras">
      <div className="absolute inset-0 bg-black/50 backdrop-blur-sm" onClick={cerrar} />
      <div className="absolute inset-y-0 right-0 max-w-full flex pl-6 sm:pl-10">
        <div className="cd-panel w-screen max-w-md flex flex-col justify-between">
          <div className="px-5 py-4 cd-head flex items-center justify-between">
            <h2 className="text-lg font-bold">Carrito de compras</h2>
            <button onClick={cerrar} className="cd-keep text-xs font-semibold flex items-center gap-1">Seguir comprando <X className="w-4 h-4" /></button>
          </div>
          <div className="p-5 flex-grow overflow-y-auto space-y-3 custom-scrollbar" id="cart-items-container">
            {cart.items.length ? cart.items.map((i) => (
              <div key={i.id_producto} className="ci">
                <img src={assetUrl(i.imagen_url, catDe[i.id_producto])} alt="" />
                <div className="flex-1 min-w-0">
                  <div className="flex justify-between gap-2">
                    <h4>{i.nombre_producto}</h4>
                    <button onClick={() => removeItem(i.id_producto)} aria-label={`Quitar ${i.nombre_producto}`} className="ci-del">
                      <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" aria-hidden="true"><path d="M3 6h18M8 6V4h8v2M6 6l1 14h10l1-14" /></svg>
                    </button>
                  </div>
                  <div className="text-xs text-gray-400">{money(i.precio_unitario)} c/u · {i.stock_disponible} disp.{i.estado_producto && i.estado_producto !== 'Activo' && <> · <span className="text-red-400 font-bold">ya no disponible</span></>}</div>
                  <div className="flex items-center justify-between mt-2">
                    <div className="qty">
                      <button onClick={() => updateCartQty(i.id_producto, -1)} aria-label="Disminuir cantidad">−</button>
                      <span>{i.cantidad}</span>
                      <button onClick={() => updateCartQty(i.id_producto, 1)} aria-label="Aumentar cantidad">+</button>
                    </div>
                    <span className="text-sm font-bold">{money(i.subtotal)}</span>
                  </div>
                </div>
              </div>
            )) : (
              <div className="text-center py-12">
                <p className="text-gray-300 font-semibold">{esAdmin() ? 'Las cuentas de administrador no tienen carrito' : 'Tu carrito está vacío'}</p>
                <button onClick={() => { cerrar(); verProductos(); }} className="mt-4 px-5 py-2.5 border border-brand-orange text-brand-orange rounded-xl text-sm font-bold">Volver al catálogo</button>
              </div>
            )}
          </div>
          <div className="p-5 cd-foot space-y-3">
            <p className="text-sm font-bold">Resumen del pedido</p>
            <div className="flex justify-between text-sm text-gray-400"><span>Productos</span><span id="cart-count-sum">{n}</span></div>
            <div className="flex justify-between text-sm text-gray-400"><span>Subtotal</span><span id="cart-subtotal">{money(cart.total)}</span></div>
            <p id="cart-note" className="text-[11px] text-gray-400">{!user && cart.items.length ? 'Inicie sesión para finalizar la compra: su carrito se conservará.' : ''}</p>
            <div className="flex justify-between items-center text-base font-bold pt-2 cd-total"><span>Total</span><span id="cart-total" className="text-xl">{money(cart.total)}</span></div>
            {/* sin productos no se puede finalizar */}
            <button id="checkout-btn" onClick={checkoutCart} disabled={!cart.items.length} className="btn-primary w-full justify-center">Finalizar compra <ArrowRight className="w-4 h-4" /></button>
            <p className="text-[11px] text-gray-400 text-center flex items-center justify-center gap-1"><Lock className="w-3 h-3" /> Pago simulado: los datos de pago no se guardan</p>
          </div>
        </div>
      </div>
    </div>
  );
}
