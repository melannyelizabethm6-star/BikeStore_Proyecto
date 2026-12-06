/* ===== Bike Store – estructura de la página: cabecera, vista actual, ventanas y pie de página ===== */
import { useEffect } from 'react';
import { useApp } from './store';
import Header from './components/Header';
import Footer, { ScrollFab } from './components/Footer';
import Carrito from './components/Carrito';
import Legal from './components/Legal';
import { ProductDetail } from './components/Producto';
import { Modal, Toasts } from './components/ui';
import Inicio from './views/Inicio';
import Catalogo from './views/Catalogo';
import Pedidos from './views/Pedidos';
import Admin from './admin/Admin';

const VISTA = { home: Inicio, catalog: Catalogo, orders: Pedidos, admin: Admin };

/* Pantalla de carga (está en index.html): se quita cuando la tienda y los productos están listos (mín. 1,2 s, máx. 8 s) */
const T0 = Date.now();
function quitarCarga() {
  const l = document.getElementById('bs-loader'); if (!l || l.classList.contains('ld-fin')) return;
  l.classList.add('ld-fin'); l.setAttribute('aria-busy', 'false');
  setTimeout(() => l.remove(), 600);
}

export default function App() {
  const { view, viewKey, listo, offline, modal, closeModal, legal, openLegal, closeLegal, detalle, closeProduct, cartOpen, setCartOpen, toasts, cargarResumen } = useApp();

  useEffect(() => {
    const cargada = new Promise((r) => (document.readyState === 'complete' ? r() : window.addEventListener('load', r, { once: true })));
    Promise.race([Promise.all([cargarResumen(), cargada]), new Promise((r) => setTimeout(r, 8000))])
      .then(() => setTimeout(quitarCarga, Math.max(0, 1200 - (Date.now() - T0))));
  }, []); // eslint-disable-line react-hooks/exhaustive-deps

  // Escape: si están abiertos los textos legales se cierran solo ellos (no el registro o pago de abajo)
  useEffect(() => {
    const onKey = (e) => {
      if (e.key !== 'Escape') return;
      if (legal) { closeLegal(); return; }
      closeModal(); closeProduct(); setCartOpen(false);
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  });

  const Vista = VISTA[view];
  return <>
    <Header />
    <a href="#main" onClick={(e) => { e.preventDefault(); document.getElementById('main')?.focus(); }} className="sr-only focus:not-sr-only focus:fixed focus:top-2 focus:left-2 focus:z-[80] focus:bg-[#8CC63F] focus:text-black focus:px-4 focus:py-2 focus:rounded-lg">Saltar al contenido</a>
    {offline && <div id="api-offline" className="bg-red-600 text-white text-sm font-semibold text-center px-4 py-2" role="alert">Sin conexión con el servidor de Bike Store. Encienda el backend (npm run dev) y recargue la página.</div>}
    <main id="main" tabIndex="-1" className="flex-grow">
      {listo && <Vista key={viewKey} />}
    </main>

    {detalle && <ProductDetail key={detalle} id={detalle} />}
    {cartOpen && <Carrito />}
    {modal && <Modal key={modal.id} ancho={modal.ancho} onClose={closeModal}>{modal.node}</Modal>}
    {legal && <Legal key={legal} tipo={legal} abrir={openLegal} cerrar={closeLegal} />}
    <ScrollFab />
    <Footer />
    <Toasts lista={toasts} />
  </>;
}
