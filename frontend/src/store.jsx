/* ===== Bike Store – estado compartido de la tienda (React Context) =====
   Todo se lee y se guarda en el backend (API REST). En el navegador solo se guardan:
   la sesión (token JWT), el tema y el carrito de un visitante sin sesión. */
import { createContext, useCallback, useContext, useEffect, useRef, useState } from 'react';
import { api, alAvisar, catDe, Session } from './lib/api';
import { MSG_ADMIN_COMPRA, SIN_MOVIMIENTO } from './lib/formato';
import { ConfirmBox } from './components/ui';
import AuthModal, { Perfil } from './components/Auth';
import Checkout from './components/Checkout';

const Ctx = createContext(null);
export const useApp = () => useContext(Ctx);

const VISTAS = { home: 'inicio', catalog: 'catalogo', orders: 'pedidos', admin: 'admin' };
const vistaDeHash = () => Object.keys(VISTAS).find((k) => '#' + VISTAS[k] === location.hash) || 'home';
// Filtros del catálogo. n cambia cada vez que se pide recargar (aunque los filtros sean iguales).
export const FILTROS0 = { cat: '', buscar: '', orden: '', precio: null, n: 0 };

const GUEST_KEY = 'bs_cart_guest';
const guestGet = () => { try { return JSON.parse(localStorage.getItem(GUEST_KEY)) || []; } catch (e) { return []; } };
const guestSet = (l) => { try { localStorage.setItem(GUEST_KEY, JSON.stringify(l)); } catch (e) { /* sin almacenamiento */ } };
function guestCart() {
  const items = guestGet().map((i) => ({ ...i, subtotal: i.cantidad * i.precio_unitario }));
  return { items, total: items.reduce((s, i) => s + i.subtotal, 0) };
}
const scrollArriba = () => window.scrollTo({ top: 0, behavior: SIN_MOVIMIENTO ? 'auto' : 'smooth' });

let seq = 0;

export function AppProvider({ children }) {
  /* ---------- Sesión ---------- */
  const [user, setUserState] = useState(Session.user());
  const userRef = useRef(user);
  const setUser = (u) => { userRef.current = u; setUserState(u); };
  const esCliente = () => !!userRef.current && userRef.current.rol_usuario === 'Cliente';
  const esAdmin = () => !!userRef.current && userRef.current.rol_usuario === 'Administrador';
  const afterLogin = useRef(false); // al iniciar sesión, continuar con el pago

  /* ---------- Avisos, ventanas y conexión ---------- */
  const [toasts, setToasts] = useState([]);
  const toast = useCallback((m, ok = true) => {
    const id = ++seq;
    setToasts((l) => [...l, { id, m, ok }]);
    setTimeout(() => setToasts((l) => l.filter((t) => t.id !== id)), 3500);
  }, []);
  const [offline, setOffline] = useState(false);
  const [modal, setModal] = useState(null);       // { id, node, ancho }
  const showModal = (node, ancho = 'max-w-lg') => setModal({ id: ++seq, node, ancho });
  const closeModal = () => setModal(null);
  const confirmar = (pregunta, txtOk, accion) => showModal(<ConfirmBox pregunta={pregunta} txtOk={txtOk} accion={accion} cerrar={closeModal} />);
  const [legal, setLegal] = useState(null);       // 'terminos' | 'privacidad'
  const [detalle, setDetalle] = useState(null);   // id del producto abierto

  /* ---------- Navegación por # (inicio, catálogo, pedidos, admin) ---------- */
  const [view, setView] = useState('home');
  const [viewKey, setViewKey] = useState(0);      // cambia en cada visita para recargar los datos de la vista
  const [listo, setListo] = useState(false);
  function mostrarVista() {
    let v = vistaDeHash();
    if (v === 'admin' && !esAdmin()) { toast('Acceso no autorizado: esta sección es solo para administradores', false); v = 'home'; history.replaceState(null, '', '#inicio'); }
    if (v === 'orders' && !esCliente()) {
      if (!userRef.current) openAuth('login');
      v = 'home'; history.replaceState(null, '', '#inicio');
    }
    setView(v); setViewKey((k) => k + 1);
    scrollArriba();
  }
  const mostrarRef = useRef(mostrarVista); mostrarRef.current = mostrarVista;
  function go(v) {
    const h = '#' + (VISTAS[v] || 'inicio');
    if (location.hash === h) mostrarVista(); else location.hash = h;
  }

  /* ---------- Catálogo: filtros, categorías y resumen ---------- */
  const [filtros, setFiltros] = useState(FILTROS0);
  const [filtrosAbiertos, setFiltrosAbiertos] = useState(false);
  const [categorias, setCategorias] = useState([]);
  const catsRef = useRef([]);
  const [resumen, setResumen] = useState({ porCategoria: {}, fotos: {}, precioMax: 0 });

  async function cargarCategorias() {
    try {
      const { categorias: c } = await api('/catalogo/categorias', { auth: false });
      catsRef.current = c; setCategorias(c);
      setFiltros((f) => (f.cat && !c.some((x) => String(x.id_categoria) === String(f.cat)) ? { ...f, cat: '' } : f));
    } catch (e) { /* el aviso de conexión ya se muestra */ }
    return catsRef.current;
  }
  // Cantidad por categoría, foto de cada categoría y precio más alto (tope de la barra de precio)
  async function cargarResumen() {
    try {
      const { productos } = await api('/catalogo', { auth: false });
      const porCategoria = {}, fotos = {};
      productos.forEach((p) => {
        porCategoria[p.nombre_categoria] = (porCategoria[p.nombre_categoria] || 0) + 1;
        catDe[p.id_producto] = p.nombre_categoria;
        if (!fotos[p.nombre_categoria] && p.imagen_url) fotos[p.nombre_categoria] = p.imagen_url;
      });
      const mayor = Math.max(0, ...productos.map((p) => Number(p.precio_producto) || 0));
      setResumen({ porCategoria, fotos, precioMax: Math.max(500000, Math.ceil(mayor / 500000) * 500000) });
    } catch (e) { /* el aviso de conexión ya se muestra */ }
  }
  // "Productos" (menú, portada, carrito, pie de página): siempre muestra TODOS los productos, sin filtros
  function verProductos() {
    setFiltros((f) => ({ ...FILTROS0, n: f.n + 1 }));
    if (location.hash === '#catalogo') scrollArriba(); else go('catalog');
  }
  // Atajos a categorías: muestran todos los productos de esa categoría (sin búsqueda ni precio anteriores)
  async function goCategoria(nombre) {
    const lista = catsRef.current.length ? catsRef.current : await cargarCategorias();
    const c = lista.find((x) => x.nombre_categoria.trim().toLowerCase() === nombre.toLowerCase());
    setFiltros((f) => ({ ...FILTROS0, cat: c ? String(c.id_categoria) : '', n: f.n + 1 }));
    if (location.hash === '#catalogo') scrollArriba(); else go('catalog');
  }
  // El buscador de la cabecera busca en toda la tienda
  function buscarCabecera(texto) {
    setFiltros((f) => ({ ...f, buscar: texto, cat: '', n: f.n + 1 }));
    if (location.hash !== '#catalogo') go('catalog');
  }
  // En celular el buscador está dentro de los filtros: se abren antes de enfocarlo
  function focusSearch() {
    go('catalog'); setFiltrosAbiertos(true);
    setTimeout(() => document.getElementById('search-input')?.focus(), 80);
  }

  /* ---------- Carrito (HU 05) ---------- */
  const [cart, setCartState] = useState({ items: [], total: 0 });
  const cartRef = useRef(cart);
  const setCart = (c) => { cartRef.current = c; setCartState(c); };
  const [cartOpen, setCartOpen] = useState(false);
  const desdeServidor = (carrito) => setCart({ items: carrito.items, total: carrito.total_carrito });

  async function cargarCarrito() {
    if (esCliente()) {
      try { const { carrito } = await api('/carrito'); desdeServidor(carrito); }
      catch (e) { setCart({ items: [], total: 0 }); }
    } else if (esAdmin()) setCart({ items: [], total: 0 });
    else setCart(guestCart());
  }
  /** Agrega al carrito validando stock. Devuelve true si se agregó. */
  async function addToCart(id, cantidad = 1, onError = null) {
    const fallo = (m) => { if (onError) onError(m); else toast(m, false); return false; };
    if (esAdmin()) return fallo(MSG_ADMIN_COMPRA);
    if (esCliente()) {
      try { const { carrito } = await api('/carrito/items', { method: 'POST', body: { id_producto: id, cantidad } }); desdeServidor(carrito); }
      catch (e) { return fallo(e.message); }
    } else {
      // Visitante: se valida contra el catálogo público y se guarda en el navegador
      let p;
      try { p = (await api('/catalogo/' + id, { auth: false })).producto; } catch (e) { return fallo(e.message); }
      if (p.cantidad_stock <= 0) return fallo('El producto está agotado');
      const l = guestGet(), it = l.find((i) => i.id_producto === id), nueva = (it ? it.cantidad : 0) + cantidad;
      if (nueva > p.cantidad_stock) return fallo(`La cantidad solicitada supera las existencias (disponibles: ${p.cantidad_stock})`);
      if (it) Object.assign(it, { cantidad: nueva, stock_disponible: p.cantidad_stock });
      else l.push({ id_producto: id, nombre_producto: p.nombre_producto, imagen_url: p.imagen_url, precio_unitario: p.precio_producto, cantidad, stock_disponible: p.cantidad_stock });
      guestSet(l); setCart(guestCart());
    }
    setCartOpen(true);
    return true;
  }
  async function updateCartQty(id, delta) {
    const it = cartRef.current.items.find((i) => i.id_producto === id);
    if (!it) return;
    const nueva = it.cantidad + delta;
    if (nueva <= 0) { removeItem(id); return; }
    if (esCliente()) {
      try { const { carrito } = await api('/carrito/items/' + id, { method: 'PUT', body: { cantidad: nueva } }); desdeServidor(carrito); }
      catch (e) { if (e.status === 404 || /ya fue pagado/.test(e.message)) cargarCarrito(); toast(e.message, false); }
    } else {
      if (nueva > it.stock_disponible) { toast(`La cantidad solicitada supera las existencias (disponibles: ${it.stock_disponible})`, false); return; }
      const l = guestGet(); const g = l.find((i) => i.id_producto === id); g.cantidad = nueva; guestSet(l); setCart(guestCart());
    }
  }
  async function removeItem(id) {
    if (esCliente()) {
      try { const { carrito } = await api('/carrito/items/' + id, { method: 'DELETE' }); desdeServidor(carrito); }
      catch (e) { if (e.status === 404 || /ya fue pagado/.test(e.message)) cargarCarrito(); toast(e.message, false); }
    } else { guestSet(guestGet().filter((i) => i.id_producto !== id)); setCart(guestCart()); }
  }

  /* ---------- Cuenta: registro, login, recuperación (HU 01–03) ---------- */
  function openAuth(mode = 'login', co = false, extra = {}) {
    afterLogin.current = co;
    if (userRef.current && mode === 'login') { showModal(<Perfil />); return; }
    showModal(<AuthModal mode={mode} {...extra} />);
  }
  // Cambia de paso (login, registro, recuperar) sin perder si después se debe continuar con el pago
  const seguirAuth = (mode, extra = {}) => openAuth(mode, afterLogin.current, extra);
  async function startSession(r) {
    Session.set({ token: r.token, usuario: r.usuario });
    setUser(r.usuario); closeModal();
    // Pasa el carrito del visitante al carrito del cliente en el servidor
    if (esCliente()) {
      const pendientes = guestGet(), avisos = [];
      for (const i of pendientes) {
        try { await api('/carrito/items', { method: 'POST', body: { id_producto: i.id_producto, cantidad: i.cantidad } }); }
        catch (e) { avisos.push(`${i.nombre_producto}: ${e.message}`); }
      }
      guestSet([]);
      if (avisos.length) toast('Algunos productos no se pasaron al carrito. ' + avisos.join(' · '), false);
    }
    await cargarCarrito();
    toast(r.message || 'Inicio de sesión exitoso');
    if (afterLogin.current && esCliente()) { afterLogin.current = false; checkoutCart(); return; }
    afterLogin.current = false;
    if (r.redireccion === '/admin/tablero') go('admin'); else verProductos();
  }
  function salirDeZonaPrivada() { if (['admin', 'orders'].includes(vistaDeHash())) go('home'); }
  function logout() {
    Session.clear(); setUser(null); closeModal(); cargarCarrito();
    toast('Sesión cerrada');
    salirDeZonaPrivada();
  }

  /* ---------- Pago simulado (HU 06) ---------- */
  async function checkoutCart() {
    if (esAdmin()) { toast(MSG_ADMIN_COMPRA, false); return; }
    if (!cartRef.current.items.length) { toast('Tu carrito está vacío', false); return; }
    if (!userRef.current) { setCartOpen(false); toast('Inicia sesión para finalizar tu compra', false); openAuth('login', true); return; }
    let r;
    // Si algo del carrito ya no se puede comprar, el carrito queda abierto y actualizado para corregirlo
    try { r = (await api('/pedidos/resumen')).resumen; } catch (e) { toast(e.message, false); cargarCarrito(); return; }
    setCartOpen(false);
    showModal(<Checkout r={r} />);
  }

  /* ---------- Arranque ---------- */
  useEffect(() => {
    alAvisar('offline', setOffline);
    alAvisar('sesionInvalida', (msg) => {
      Session.clear(); setUser(null); cargarCarrito();
      toast(msg + '. Inicie sesión nuevamente', false);
      salirDeZonaPrivada();
    });
    (async () => {
      // Verifica que la sesión guardada siga vigente y actualiza rol/estado
      if (Session.token()) {
        try { const { usuario: u } = await api('/auth/perfil'); Session.set({ token: Session.token(), usuario: u }); setUser(u); }
        catch (e) { setUser(Session.user()); }
      }
      await Promise.all([cargarCategorias(), cargarCarrito()]);
      setListo(true);
      mostrarRef.current();
    })();
    const onHash = () => mostrarRef.current();
    window.addEventListener('hashchange', onHash);
    return () => window.removeEventListener('hashchange', onHash);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const value = {
    user, esCliente, esAdmin, toast, toasts, offline,
    modal, showModal, closeModal, confirmar, legal, openLegal: setLegal, closeLegal: () => setLegal(null),
    detalle, openProduct: setDetalle, closeProduct: () => setDetalle(null),
    view, viewKey, listo, go,
    filtros, setFiltros, filtrosAbiertos, setFiltrosAbiertos, categorias, cargarCategorias, resumen, cargarResumen,
    verProductos, goCategoria, buscarCabecera, focusSearch,
    cart, cartOpen, setCartOpen, cargarCarrito, addToCart, updateCartQty, removeItem,
    openAuth, seguirAuth, startSession, logout, checkoutCart
  };
  return <Ctx.Provider value={value}>{children}</Ctx.Provider>;
}
