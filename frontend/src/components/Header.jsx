/* ===== Cabecera: logo, menú, buscador, tema, cuenta y carrito ===== */
import { useEffect, useState } from 'react';
import { Menu, Moon, Search, ShoppingCart, Sun } from 'lucide-react';
import { useApp } from '../store';
import { Emblema } from './Logo';

const CATS = ['Bicicletas', 'Cascos', 'Accesorios', 'Repuestos'];

/* --- Tema claro / oscuro (se guarda en el navegador) --- */
export function useTema() {
  const [oscuro, setOscuro] = useState(() => document.documentElement.classList.contains('dark'));
  const cambiar = () => {
    const d = document.documentElement.classList.toggle('dark');
    try { localStorage.setItem('bs_theme', d ? 'dark' : 'light'); } catch (e) { /* sin almacenamiento */ }
    setOscuro(d);
  };
  return [oscuro, cambiar];
}

export default function Header() {
  const { user, esCliente, esAdmin, view, filtros, categorias, cart, go, verProductos, goCategoria, buscarCabecera, focusSearch, openAuth, setCartOpen } = useApp();
  const [menu, setMenu] = useState(false);
  const [oscuro, cambiarTema] = useTema();
  const [busca, setBusca] = useState(filtros.buscar);
  useEffect(() => { setBusca(filtros.buscar); }, [filtros.buscar, filtros.n]);
  useEffect(() => { const c = () => setMenu(false); window.addEventListener('hashchange', c); return () => window.removeEventListener('hashchange', c); }, []);
  useEffect(() => { // sombra de la cabecera al bajar
    const h = () => document.getElementById('site-header')?.classList.toggle('scrolled', scrollY > 10);
    window.addEventListener('scroll', h, { passive: true }); h();
    return () => window.removeEventListener('scroll', h);
  }, []);

  const catActual = filtros.cat ? (categorias.find((c) => String(c.id_categoria) === String(filtros.cat))?.nombre_categoria || '') : '';
  // "Productos" queda marcado solo cuando se ven todos (sin categoría)
  const activo = (k) => (k === 'catalog' ? view === 'catalog' && !catActual : view === k);
  const catOn = (n) => view === 'catalog' && n.toLowerCase() === catActual.toLowerCase();
  const cur = (on) => (on ? 'page' : undefined);
  const nItems = cart.items.reduce((s, i) => s + i.cantidad, 0);
  const cerrar = (fn) => () => { fn(); setMenu(false); };

  return (
    <header id="site-header" className="site-header bs-header sticky top-0 z-40">
      <div className="max-w-[1600px] mx-auto px-4 sm:px-6 lg:px-8 h-[72px] flex items-center gap-3 lg:gap-6">
        <button type="button" onClick={() => go('home')} aria-label="BIKE STORE - Ir al inicio" className="brand-logo-trigger flex items-center gap-3.5 text-left group focus:outline-none rounded-full pr-2">
          <div className="brand-emblem relative w-12 h-12 rounded-full flex-shrink-0 shadow-lg shadow-black/30 overflow-hidden ring-2 ring-[#8CC63F]/70"><Emblema /></div>
          <div className="flex flex-col">
            <div className="flex items-center tracking-tight leading-none">
              <span className="text-xl sm:text-2xl font-black uppercase text-white">BIKE</span>
              <span className="text-xl sm:text-2xl font-light uppercase text-[#8CC63F] ml-1">STORE</span>
            </div>
            <span className="text-[10px] font-bold uppercase tracking-[0.26em] logo-sub mt-1 leading-none">TIENDA ONLINE</span>
          </div>
        </button>

        {/* Menú de escritorio */}
        <nav className="hnav hidden xl:flex items-center gap-1 text-sm font-semibold" aria-label="Principal">
          <button onClick={() => go('home')} id="nav-home" aria-current={cur(activo('home'))} className={'nav-link' + (activo('home') ? ' text-brand-orange' : '')}>Inicio</button>
          <button onClick={verProductos} id="nav-catalog" aria-current={cur(activo('catalog'))} className={'nav-link' + (activo('catalog') ? ' text-brand-orange' : '')}>Productos</button>
          {CATS.map((n) => <button key={n} onClick={() => goCategoria(n)} aria-current={cur(catOn(n))} className={'nav-link' + (catOn(n) ? ' is-cat' : '')}>{n}</button>)}
          {esCliente() && <button onClick={() => go('orders')} id="nav-orders" aria-current={cur(activo('orders'))} className={'nav-link' + (activo('orders') ? ' text-brand-orange' : '')}>Mis pedidos</button>}
          {esAdmin() && <button onClick={() => go('admin')} id="nav-admin" aria-current={cur(activo('admin'))} className={'nav-link nav-admin' + (activo('admin') ? ' text-brand-orange' : '')}>Admin</button>}
        </nav>

        {/* Buscador */}
        <form className="hsearch hidden md:flex ml-auto" role="search" onSubmit={(e) => { e.preventDefault(); buscarCabecera(busca.trim()); }}>
          <label htmlFor="header-search" className="sr-only">Buscar productos</label>
          <input id="header-search" type="search" placeholder="Buscar..." autoComplete="off" value={busca} onChange={(e) => setBusca(e.target.value)} />
          <button type="submit" aria-label="Buscar"><Search className="w-4 h-4" /></button>
        </form>

        {/* Acciones */}
        <div className="hactions flex items-center gap-1 sm:gap-2 ml-auto md:ml-0">
          <button onClick={focusSearch} aria-label="Buscar productos" className="hbtn hidden sm:grid md:hidden"><Search className="w-5 h-5" /></button>
          <button onClick={cambiarTema} title="Cambiar Tema (Claro/Oscuro)" aria-label="Cambiar tema claro u oscuro" className="hbtn hidden sm:grid">
            {oscuro ? <Moon className="w-5 h-5" /> : <Sun className="w-5 h-5" />}
          </button>
          <button id="user-btn" onClick={() => openAuth('login')} className="huser max-w-[6.5rem] sm:max-w-[12rem] truncate">{user ? user.nombre_usuario.split(' ')[0] : 'Ingresar'}</button>
          <button onClick={() => setCartOpen(true)} aria-label="Abrir carrito" className="hbtn relative">
            <ShoppingCart className="w-5 h-5" />
            <span id="cart-badge" className="cart-dot absolute -top-0.5 -right-0.5 text-[10px] min-w-[18px] h-[18px] px-1 rounded-full flex items-center justify-center font-bold">{nItems}</span>
          </button>
          <button id="menu-btn" onClick={() => setMenu(!menu)} aria-label="Abrir menú" aria-expanded={menu} aria-controls="mobile-menu" className="hbtn xl:hidden"><Menu className="w-6 h-6" /></button>
        </div>
      </div>

      {/* Menú de celular y tablet */}
      <nav id="mobile-menu" aria-label="Navegación móvil" className={'mmenu xl:hidden' + (menu ? '' : ' hidden')}>
        <button onClick={cerrar(() => go('home'))} id="mnav-home" aria-current={cur(activo('home'))} className="mnav">Inicio</button>
        <button onClick={cerrar(verProductos)} id="mnav-catalog" aria-current={cur(activo('catalog'))} className="mnav">Productos</button>
        {CATS.map((n) => <button key={n} onClick={cerrar(() => goCategoria(n))} className="mnav">{n}</button>)}
        {esCliente() && <button onClick={cerrar(() => go('orders'))} id="mnav-orders" aria-current={cur(activo('orders'))} className="mnav">Mis pedidos</button>}
        {esAdmin() && <button onClick={cerrar(() => go('admin'))} id="mnav-admin" aria-current={cur(activo('admin'))} className="mnav">Admin</button>}
        <button onClick={cerrar(focusSearch)} className="mnav sm:hidden">Buscar</button>
        <button onClick={cambiarTema} className="mnav sm:hidden">Cambiar tema</button>
      </nav>
    </header>
  );
}
