/* ===== Tarjeta de producto y detalle del producto (HU 04, HU 05) ===== */
import { useEffect, useState } from 'react';
import { CreditCard, FileText, ShieldCheck, X } from 'lucide-react';
import { useApp } from '../store';
import { api, assetUrl } from '../lib/api';
import { LOW, money, stockTxt } from '../lib/formato';
import { BusyButton, useBusy, useFocusTrap } from './ui';

export function ProductCard({ p }) {
  const { openProduct, addToCart } = useApp();
  const [busy, run] = useBusy();
  const s = p.cantidad_stock, o = s <= 0, l = !o && s <= LOW, id = p.id_producto;
  return (
    <article className="product-card pc2">
      <button type="button" className="pc-media" onClick={() => openProduct(id)} aria-label={`Ver detalles de ${p.nombre_producto}`}>
        <img loading="lazy" src={assetUrl(p.imagen_url, p.nombre_categoria)} alt={p.nombre_producto} className={'pc-img ' + (o ? 'opacity-40' : '')} />
        <span className="pc-shine" aria-hidden="true" />
        <span className={'pc-badge ' + (o ? 'out' : l ? 'low' : 'ok')}>{o ? 'Agotado' : l ? 'Quedan ' + s : 'Disponible'}</span>
      </button>
      <div className="pc-body">
        <span className="pc-cat">{p.nombre_categoria}</span>
        <h3 className="pc-title line-clamp-2"><button type="button" onClick={() => openProduct(id)}>{p.nombre_producto}</button></h3>
        <div className="pc-price">{money(p.precio_producto)}</div>
        <p className={'pc-stock ' + (o ? 'out' : l ? 'low' : '')}>{stockTxt(s)}</p>
        <div className="pc-actions"><BusyButton busy={busy} disabled={o} onClick={() => run(() => addToCart(id, 1))} className="btn-primary btn-sm">Agregar al carrito</BusyButton></div>
      </div>
    </article>
  );
}

/* Detalle: foto, precio, disponibilidad, descripción y cantidad con − / + */
export function ProductDetail({ id }) {
  const { closeProduct, addToCart } = useApp();
  const [p, setP] = useState(null);
  const [error, setError] = useState('');
  const [qty, setQty] = useState('1');
  const [qErr, setQErr] = useState('');
  const [busy, run] = useBusy();
  const ref = useFocusTrap(!!(p || error), '#d-qty');

  useEffect(() => {
    let vivo = true;
    api('/catalogo/' + id, { auth: false })
      .then((r) => { if (vivo) setP(r.producto); })
      .catch((e) => { if (vivo) setError(e.message); });
    return () => { vivo = false; };
  }, [id]);

  if (!p && !error) return null; // se abre cuando llega la información (como antes)
  const s = p ? p.cantidad_stock : 0, o = s <= 0, low = !o && s <= LOW;
  const paso = (d) => setQty(String(Math.min(s || 1, Math.max(1, (Number(qty) || 1) + d))));
  const agregar = () => {
    const q = Number(qty);
    if (!Number.isInteger(q) || q < 1) { setQErr('Ingrese una cantidad válida (mínimo 1)'); return; }
    run(async () => { if (await addToCart(p.id_producto, q, setQErr)) closeProduct(); });
  };

  return (
    <div ref={ref} id="product-modal" role="dialog" aria-modal="true" aria-labelledby="pm-title" className="fixed inset-0 z-50 bg-black/60 backdrop-blur-sm flex items-center justify-center p-3 sm:p-4 overflow-y-auto">
      <div className="pm-box max-w-5xl w-full max-h-[92vh] overflow-y-auto custom-scrollbar relative p-5 md:p-8">
        <button onClick={closeProduct} aria-label="Cerrar" className="pm-close absolute top-3 right-3 p-2 rounded-full z-10"><X className="w-5 h-5" /></button>
        <div className="grid md:grid-cols-2 gap-6 md:gap-10 items-start" id="modal-content">
          {error ? (
            <div className="md:col-span-2 text-center py-10">
              <h2 id="pm-title" className="text-xl font-black">{error}</h2>
              <button onClick={closeProduct} className="mt-5 px-6 py-3 bg-brand-orange rounded-xl font-bold text-sm">Volver al catálogo</button>
            </div>
          ) : <>
            <div><img src={assetUrl(p.imagen_url, p.nombre_categoria)} alt={p.nombre_producto} className={'pm-img ' + (o ? 'opacity-50' : '')} /></div>
            <div className="space-y-4">
              <p className="text-xs text-gray-400">Inicio › {p.nombre_categoria} › {p.nombre_producto}</p>
              <h2 id="pm-title" className="pm-title">{p.nombre_producto}</h2>
              <div className="pm-price">{money(p.precio_producto)} <span className="text-sm font-semibold text-gray-400">COP</span></div>
              <p className={'pc-badge ' + (o ? 'out' : low ? 'low' : 'ok')} style={{ position: 'static', display: 'inline-block' }}>{o ? 'Agotado' : low ? 'Disponible · quedan ' + s : 'Disponible'}</p>
              <p className="text-xs text-gray-400">Cantidad disponible: <strong>{s}</strong> {s === 1 ? 'unidad' : 'unidades'}</p>
              <p className="text-sm leading-relaxed text-gray-400">{p.descripcion_producto}</p>
              {o ? <>
                <button disabled aria-disabled="true" className="btn-primary w-full justify-center">Agregar al carrito</button>
                <p className="text-xs text-gray-400">Este producto está agotado.</p>
              </> : (
                <div>
                  <label className="block text-xs font-semibold text-gray-400 mb-1" htmlFor="d-qty">Cantidad</label>
                  <div className="flex flex-wrap items-center gap-3">
                    <div className="qty">
                      <button type="button" onClick={() => paso(-1)} aria-label="Disminuir cantidad">−</button>
                      <input id="d-qty" type="number" min="1" max={s} value={qty} inputMode="numeric" onChange={(e) => setQty(e.target.value)} />
                      <button type="button" onClick={() => paso(1)} aria-label="Aumentar cantidad">+</button>
                    </div>
                    <BusyButton busy={busy} onClick={agregar} className="btn-primary flex-1 justify-center">Agregar al carrito</BusyButton>
                  </div>
                  <p id="d-qty-err" className="field-err" aria-live="polite">{qErr}</p>
                </div>
              )}
              <div className="pm-perks"><span><CreditCard /> Tarjeta o Nequi</span><span><FileText /> Factura en PDF</span><span><ShieldCheck /> Retracto en 5 días</span></div>
              <button onClick={closeProduct} className="pc-more">← Volver al catálogo</button>
            </div>
          </>}
        </div>
      </div>
    </div>
  );
}
