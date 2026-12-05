/* ===== Bike Store – tienda: catálogo, carrito, cuenta, pago y pedidos =====
   Todo se lee y se guarda en el backend (API REST). En el navegador solo se guardan:
   la sesión (token JWT), el tema y el carrito de un visitante sin sesión. */

const LOW = 5;                       // umbral visual de "quedan pocas" (igual a STOCK_BAJO_UMBRAL del backend)
const GUEST_KEY = 'bs_cart_guest';
const VISTAS = { home: 'inicio', catalog: 'catalogo', orders: 'pedidos', admin: 'admin' };

let catalogo = [];                   // productos visibles con los filtros actuales
let cart = { items: [], total: 0 };  // carrito mostrado (servidor si es Cliente; local si es visitante)
let afterLogin = false;              // al iniciar sesión, continuar con el pago
let preguntasCache = null;
let rec = { correo: '', pregunta: '', token: '' };
let authNote = '';

const usuario = () => Session.user();
const esCliente = () => usuario() && usuario().rol_usuario === 'Cliente';
const esAdmin = () => usuario() && usuario().rol_usuario === 'Administrador';

/* ====================== Navegación ====================== */
function switchView(v) {
  const h = '#' + (VISTAS[v] || 'inicio');
  if (location.hash === h) mostrarVista(); else location.hash = h;
}
function vistaActual() {
  const h = location.hash.replace('#', '');
  return Object.keys(VISTAS).find((k) => VISTAS[k] === h) || 'home';
}
function mostrarVista() {
  let v = vistaActual();
  if (v === 'admin' && !esAdmin()) { toast('Acceso no autorizado: esta sección es solo para administradores', false); v = 'home'; history.replaceState(null, '', '#inicio'); }
  if (v === 'orders' && !esCliente()) {
    if (!usuario()) { openAuth('login'); }
    v = 'home'; history.replaceState(null, '', '#inicio');
  }
  document.querySelectorAll('.view-section').forEach((s) => s.classList.add('hidden'));
  $('view-' + v).classList.remove('hidden');
  ['home', 'catalog', 'orders', 'admin'].forEach((k) => ['nav-', 'mnav-'].forEach((p) => {
    const b = $(p + k); if (!b) return;
    if (k === v) b.setAttribute('aria-current', 'page'); else b.removeAttribute('aria-current');
    if (p === 'nav-') { b.classList.toggle('text-brand-orange', k === v); }
  }));
  window.scrollTo({ top: 0, behavior: 'smooth' });
  if (v === 'home') cargarInicio();
  if (v === 'catalog') cargarCatalogo();
  if (v === 'orders') cargarPedidos();
  if (v === 'admin') renderAdmin();
}
window.addEventListener('hashchange', mostrarVista);

function focusSearch() { switchView('catalog'); setTimeout(() => $('search-input').focus(), 50); }

/* ====================== Catálogo (HU 04) ====================== */
const stockTxt = (n) => (n <= 0 ? 'Sin unidades disponibles' : n + (n === 1 ? ' unidad disponible' : ' unidades disponibles'));
function card(p) {
  const s = p.cantidad_stock, o = s <= 0, l = !o && s <= LOW;
  const n = esc(p.nombre_producto), id = p.id_producto;
  return `<article class="product-card pc2"><button type="button" class="pc-media" onclick="openProductModal(${id})" aria-label="Ver detalles de ${n}"><img loading="lazy" src="${esc(assetUrl(p.imagen_url, p.nombre_categoria))}" alt="${n}" class="pc-img ${o ? 'opacity-40' : ''}"><span class="pc-shine" aria-hidden="true"></span><span class="pc-badge ${o ? 'out' : l ? 'low' : 'ok'}">${o ? 'Agotado' : l ? 'Quedan ' + s : 'Disponible'}</span></button><div class="pc-body"><span class="pc-cat">${esc(p.nombre_categoria)}</span><h3 class="pc-title line-clamp-2"><button type="button" onclick="openProductModal(${id})">${n}</button></h3><div class="pc-price">${money(p.precio_producto)}</div><p class="pc-stock ${o ? 'out' : l ? 'low' : ''}">${stockTxt(s)}</p><div class="pc-actions"><button ${o ? 'disabled' : ''} onclick="addToCart(${id},1,this)" class="btn-primary btn-sm">Agregar al carrito</button></div></div></article>`;
}
const vacioHtml = (txt, boton = '') => `<div class="col-span-full py-12 text-center"><p class="text-gray-300 font-semibold">${txt}</p>${boton}</div>`;

async function cargarCategorias() {
  try {
    const { categorias } = await api('/catalogo/categorias', { auth: false });
    const s = $('filter-category'), v = s.value;
    s.innerHTML = '<option value="">Categoría (Todas)</option>' + categorias.map((c) => `<option value="${c.id_categoria}">${esc(c.nombre_categoria)}</option>`).join('');
    s.value = [...s.options].some((o) => o.value === v) ? v : '';
  } catch (e) { /* el aviso de conexión ya se muestra */ }
}

async function cargarInicio() {
  const fb = $('featured-bikes-grid'), ac = $('accessories-grid');
  try {
    const { productos } = await api('/catalogo', { auth: false });
    const bicis = productos.filter((p) => /bici/i.test(p.nombre_categoria));
    const otros = productos.filter((p) => !/bici/i.test(p.nombre_categoria));
    fb.innerHTML = bicis.length ? bicis.slice(0, 4).map(card).join('') : vacioHtml('No hay bicicletas disponibles por ahora');
    ac.innerHTML = otros.length ? otros.slice(0, 5).map(card).join('') : vacioHtml('No hay accesorios disponibles por ahora');
  } catch (e) {
    fb.innerHTML = vacioHtml(esc(e.message)); ac.innerHTML = '';
  }
}

let busquedaTimer = null;
function handleSearch() { clearTimeout(busquedaTimer); busquedaTimer = setTimeout(cargarCatalogo, 300); }
function applyFilters() { cargarCatalogo(); }
function limpiarFiltros() {
  $('search-input').value = '';
  ['filter-category', 'filter-price', 'filter-sort'].forEach((i) => ($(i).selectedIndex = 0));
}
function resetCatalog() { limpiarFiltros(); cargarCatalogo(); }
// "Productos" (menú, portada, carrito, pie de página): siempre muestra TODOS los productos, sin filtros
function verProductos() {
  limpiarFiltros();
  if (location.hash === '#catalogo') { cargarCatalogo(); window.scrollTo({ top: 0, behavior: 'smooth' }); } else switchView('catalog');
}

// El catálogo se pinta por tandas para no cargar cientos de tarjetas a la vez
const POR_TANDA = 24;
let catVisibles = POR_TANDA;
const verMasHtml = () => (catVisibles < catalogo.length
  ? `<div id="ver-mas" class="col-span-full flex flex-col items-center gap-2 pt-4"><p class="text-xs text-gray-400">Mostrando ${catVisibles} de ${catalogo.length}</p><button onclick="verMas()" class="px-6 py-2.5 border border-brand-orange text-brand-orange hover:bg-brand-orange hover:text-black rounded-xl text-sm font-bold">Ver más productos</button></div>` : '');
function verMas() {
  const grid = $('catalog-products-grid'), desde = catVisibles;
  catVisibles = Math.min(catVisibles + POR_TANDA, catalogo.length);
  $('ver-mas')?.remove();
  grid.insertAdjacentHTML('beforeend', catalogo.slice(desde, catVisibles).map(card).join('') + verMasHtml());
}

let catPeticion = 0; // solo se pinta la respuesta de la última búsqueda (evita mostrar una lista vieja)
async function cargarCatalogo() {
  const grid = $('catalog-products-grid'), mia = ++catPeticion;
  const q = new URLSearchParams();
  if ($('filter-category').value) q.set('categoria', $('filter-category').value);
  if ($('search-input').value.trim()) q.set('buscar', $('search-input').value.trim());
  if ($('filter-sort').value) q.set('orden', $('filter-sort').value);
  try {
    const { productos } = await api('/catalogo' + (q.toString() ? '?' + q : ''), { auth: false });
    if (mia !== catPeticion) return;
    // Filtro de rango de precio: se aplica en el navegador sobre la lista del backend
    const [min, max] = ($('filter-price').value || '-').split('-').map((x) => (x === '' ? null : Number(x)));
    catalogo = productos.filter((p) => (min === null || p.precio_producto >= min) && (max === null || p.precio_producto <= max));
    $('catalog-count').textContent = `(${catalogo.length})`;
    catVisibles = POR_TANDA;
    grid.innerHTML = catalogo.length ? catalogo.slice(0, catVisibles).map(card).join('') + verMasHtml()
      : vacioHtml('No hay productos disponibles con esos criterios', '<button onclick="resetCatalog()" class="mt-4 px-5 py-2.5 border border-brand-orange text-brand-orange rounded-xl text-sm font-bold">Ver todos los productos</button>');
  } catch (e) {
    if (mia !== catPeticion) return;
    $('catalog-count').textContent = '';
    grid.innerHTML = vacioHtml(esc(e.message));
  }
}

/* --- Detalle de producto --- */
let detailFocus = null;
async function openProductModal(id) {
  const c = $('modal-content'), m = $('product-modal');
  detailFocus = document.activeElement;
  try {
    const { producto: p } = await api('/catalogo/' + id, { auth: false });
    const s = p.cantidad_stock, o = s <= 0, low = !o && s <= LOW;
    c.innerHTML = `<div><img src="${esc(assetUrl(p.imagen_url, p.nombre_categoria))}" alt="${esc(p.nombre_producto)}" class="pm-img ${o ? 'opacity-50' : ''}"></div>
      <div class="space-y-4">
        <p class="text-xs text-gray-400">Inicio › ${esc(p.nombre_categoria)} › ${esc(p.nombre_producto)}</p>
        <h2 id="pm-title" class="pm-title">${esc(p.nombre_producto)}</h2>
        <div class="pm-price">${money(p.precio_producto)} <span class="text-sm font-semibold text-gray-400">COP</span></div>
        <p class="pc-badge ${o ? 'out' : low ? 'low' : 'ok'}" style="position:static;display:inline-block">${o ? 'Agotado' : low ? 'Disponible · quedan ' + s : 'Disponible'}</p>
        <p class="text-xs text-gray-400">Cantidad disponible: <strong>${s}</strong> ${s === 1 ? 'unidad' : 'unidades'}</p>
        <p class="text-sm leading-relaxed text-gray-400">${esc(p.descripcion_producto)}</p>
        ${o ? `<button disabled aria-disabled="true" class="btn-primary w-full justify-center">Agregar al carrito</button><p class="text-xs text-gray-400">Este producto está agotado.</p>`
        : `<div><label class="block text-xs font-semibold text-gray-400 mb-1" for="d-qty">Cantidad</label>
        <div class="flex flex-wrap items-center gap-3"><div class="qty"><button type="button" onclick="pasoCantidad(-1)" aria-label="Disminuir cantidad">−</button><input id="d-qty" type="number" min="1" max="${s}" value="1" inputmode="numeric"><button type="button" onclick="pasoCantidad(1)" aria-label="Aumentar cantidad">+</button></div>
        <button onclick="addDetail(${p.id_producto},this)" class="btn-primary flex-1 justify-center">Agregar al carrito</button></div><p id="d-qty-err" class="field-err" aria-live="polite"></p></div>`}
        <div class="pm-perks"><span><i data-lucide="credit-card"></i> Tarjeta o Nequi</span><span><i data-lucide="file-text"></i> Factura en PDF</span><span><i data-lucide="shield-check"></i> Retracto en 5 días</span></div>
        <button onclick="closeProductModal()" class="pc-more">← Volver al catálogo</button>
      </div>`;
    refreshIcons();
  } catch (e) {
    c.innerHTML = `<div class="md:col-span-2 text-center py-10"><h2 id="pm-title" class="text-xl font-black">${esc(e.message)}</h2><button onclick="closeProductModal()" class="mt-5 px-6 py-3 bg-brand-orange rounded-xl font-bold text-sm">Volver al catálogo</button></div>`;
  }
  m.setAttribute('role', 'dialog'); m.setAttribute('aria-modal', 'true'); m.setAttribute('aria-labelledby', 'pm-title');
  if (!m._t) { m._t = 1; m.addEventListener('keydown', trapTab); }
  m.classList.remove('hidden');
  const f = m.querySelector('#d-qty') || m.querySelector('button:not([aria-label])'); if (f) f.focus();
}
async function addDetail(id, btn) {
  const q = Number($('d-qty').value), er = $('d-qty-err');
  if (!Number.isInteger(q) || q < 1) { er.textContent = 'Ingrese una cantidad válida (mínimo 1)'; return; }
  const ok = await addToCart(id, q, btn, (m) => (er.textContent = m));
  if (ok) closeProductModal();
}
function closeProductModal() {
  const m = $('product-modal');
  if (m.classList.contains('hidden')) return;
  m.classList.add('hidden');
  if (detailFocus && detailFocus.focus) try { detailFocus.focus(); } catch (e) {}
}

/* ====================== Carrito (HU 05) ====================== */
const guestGet = () => { try { return JSON.parse(localStorage.getItem(GUEST_KEY)) || []; } catch (e) { return []; } };
const guestSet = (l) => { try { localStorage.setItem(GUEST_KEY, JSON.stringify(l)); } catch (e) {} };
function guestCart() {
  const items = guestGet().map((i) => ({ ...i, subtotal: i.cantidad * i.precio_unitario }));
  return { items, total: items.reduce((s, i) => s + i.subtotal, 0) };
}

async function cargarCarrito() {
  if (esCliente()) {
    try { const { carrito } = await api('/carrito'); cart = { items: carrito.items, total: carrito.total_carrito }; }
    catch (e) { cart = { items: [], total: 0 }; }
  } else if (esAdmin()) cart = { items: [], total: 0 };
  else cart = guestCart();
  updateCartUI();
}

const MSG_ADMIN_COMPRA = 'La cuenta de administrador no realiza compras. Inicie sesión con una cuenta de cliente';

async function addToCart(id, cantidad = 1, btn = null, onError = null) {
  const fallo = (m) => { if (onError) onError(m); else toast(m, false); return false; };
  if (esAdmin()) return fallo(MSG_ADMIN_COMPRA);
  return conCarga(btn, async () => {
    if (esCliente()) {
      try {
        const { carrito } = await api('/carrito/items', { method: 'POST', body: { id_producto: id, cantidad } });
        cart = { items: carrito.items, total: carrito.total_carrito };
      } catch (e) { return fallo(e.message); }
    } else {
      // Visitante: se valida contra el catálogo público y se guarda en el navegador
      let p;
      try { p = (await api('/catalogo/' + id, { auth: false })).producto; } catch (e) { return fallo(e.message); }
      if (p.cantidad_stock <= 0) return fallo('El producto está agotado');
      const l = guestGet(), it = l.find((i) => i.id_producto === id), nueva = (it ? it.cantidad : 0) + cantidad;
      if (nueva > p.cantidad_stock) return fallo(`La cantidad solicitada supera las existencias (disponibles: ${p.cantidad_stock})`);
      if (it) Object.assign(it, { cantidad: nueva, stock_disponible: p.cantidad_stock });
      else l.push({ id_producto: id, nombre_producto: p.nombre_producto, imagen_url: p.imagen_url, precio_unitario: p.precio_producto, cantidad, stock_disponible: p.cantidad_stock });
      guestSet(l); cart = guestCart();
    }
    updateCartUI(); toggleCartDrawer(true);
    return true;
  });
}

async function updateCartQty(id, delta) {
  const it = cart.items.find((i) => i.id_producto === id);
  if (!it) return;
  const nueva = it.cantidad + delta;
  if (nueva <= 0) return removeItem(id);
  if (esCliente()) {
    try { const { carrito } = await api('/carrito/items/' + id, { method: 'PUT', body: { cantidad: nueva } }); cart = { items: carrito.items, total: carrito.total_carrito }; }
    catch (e) { if (e.status === 404 || /ya fue pagado/.test(e.message)) cargarCarrito(); return toast(e.message, false); }
  } else {
    if (nueva > it.stock_disponible) return toast(`La cantidad solicitada supera las existencias (disponibles: ${it.stock_disponible})`, false);
    const l = guestGet(); const g = l.find((i) => i.id_producto === id); g.cantidad = nueva; guestSet(l); cart = guestCart();
  }
  updateCartUI();
}

async function removeItem(id) {
  if (esCliente()) {
    try { const { carrito } = await api('/carrito/items/' + id, { method: 'DELETE' }); cart = { items: carrito.items, total: carrito.total_carrito }; }
    catch (e) { if (e.status === 404 || /ya fue pagado/.test(e.message)) cargarCarrito(); return toast(e.message, false); }
  } else { guestSet(guestGet().filter((i) => i.id_producto !== id)); cart = guestCart(); }
  updateCartUI();
}

function updateCartUI() {
  $('cart-badge').textContent = cart.items.reduce((s, i) => s + i.cantidad, 0);
  $('cart-note').textContent = !usuario() && cart.items.length ? 'Inicie sesión para finalizar la compra: su carrito se conservará.' : '';
  if ($('cart-count-sum')) $('cart-count-sum').textContent = cart.items.reduce((s, i) => s + i.cantidad, 0);
  $('cart-items-container').innerHTML = cart.items.length ? cart.items.map((i) => `<div class="ci"><img src="${esc(assetUrl(i.imagen_url, catDe[i.id_producto]))}" alt=""><div class="flex-1 min-w-0"><div class="flex justify-between gap-2"><h4>${esc(i.nombre_producto)}</h4><button onclick="removeItem(${i.id_producto})" aria-label="Quitar ${esc(i.nombre_producto)}" class="ci-del"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M3 6h18M8 6V4h8v2M6 6l1 14h10l1-14"/></svg></button></div><div class="text-xs text-gray-400">${money(i.precio_unitario)} c/u · ${i.stock_disponible} disp.${i.estado_producto && i.estado_producto !== 'Activo' ? ' · <span class="text-red-400 font-bold">ya no disponible</span>' : ''}</div><div class="flex items-center justify-between mt-2"><div class="qty"><button onclick="updateCartQty(${i.id_producto},-1)" aria-label="Disminuir cantidad">−</button><span>${i.cantidad}</span><button onclick="updateCartQty(${i.id_producto},1)" aria-label="Aumentar cantidad">+</button></div><span class="text-sm font-bold">${money(i.subtotal)}</span></div></div></div>`).join('')
    : `<div class="text-center py-12"><p class="text-gray-300 font-semibold">${esAdmin() ? 'Las cuentas de administrador no tienen carrito' : 'Tu carrito está vacío'}</p><button onclick="toggleCartDrawer(false);verProductos()" class="mt-4 px-5 py-2.5 border border-brand-orange text-brand-orange rounded-xl text-sm font-bold">Volver al catálogo</button></div>`;
  if ($('checkout-btn')) $('checkout-btn').disabled = !cart.items.length; // sin productos no se puede finalizar
  $('cart-total').textContent = money(cart.total); if ($('cart-subtotal')) $('cart-subtotal').textContent = money(cart.total);
}

let cartFocus = null;
function toggleCartDrawer(open) {
  const d = $('cart-drawer');
  if (open) {
    cartFocus = document.activeElement;
    d.classList.remove('hidden');
    d.setAttribute('role', 'dialog'); d.setAttribute('aria-modal', 'true'); d.setAttribute('aria-label', 'Carrito de compras');
    if (!d._t) { d._t = 1; d.addEventListener('keydown', trapTab); }
    const b = d.querySelector('button'); if (b) b.focus();
  } else if (!d.classList.contains('hidden')) {
    d.classList.add('hidden');
    if (cartFocus && cartFocus.focus) try { cartFocus.focus(); } catch (e) {}
  }
}

/* ====================== Cuenta: registro, login, recuperación (HU 01–03) ====================== */
// Autorización de datos personales (Ley 1581 de 2012, art. 9): casilla obligatoria, sin marcar por defecto
const ACEPTA_HTML = `<div class="mb-4"><label class="flex items-start gap-2 text-xs text-gray-300 cursor-pointer"><input id="a-acepta" type="checkbox" class="mt-0.5 w-4 h-4 shrink-0 accent-orange-500"><span>He leído y acepto los <button type="button" onclick="openLegal('terminos')" class="text-brand-teal underline">Términos y condiciones</button> y autorizo el tratamiento de mis datos personales según la <button type="button" onclick="openLegal('privacidad')" class="text-brand-teal underline">Política de tratamiento de datos</button> (Ley 1581 de 2012).</span></label><p id="a-acepta-err" class="field-err" aria-live="polite"></p></div>`;
const pwOk = (p) => /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9]).{8,64}$/.test(p) && new TextEncoder().encode(p).length <= 72;
const PW_HELP = 'Entre 8 y 64 caracteres, con mayúscula, minúscula, número y carácter especial.';
const pwLargo = (p) => p.length > 64 || new TextEncoder().encode(p).length > 72;
const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

function updateNav() {
  const u = usuario();
  $('user-btn').textContent = u ? u.nombre_usuario.split(' ')[0] : 'Ingresar';
  document.querySelectorAll('.admin-link').forEach((b) => b.classList.toggle('hidden', !esAdmin()));
  document.querySelectorAll('.cliente-link').forEach((b) => b.classList.toggle('hidden', !esCliente()));
}

async function openAuth(mode = 'login', co = false) {
  afterLogin = co;
  const u = usuario();
  if (u && mode === 'login') {
    return showModal(`<h2 class="text-xl font-black mb-1 pr-10">Hola, ${esc(u.nombre_usuario)}</h2><p class="text-sm text-gray-400 mb-5">${esc(u.correo_usuario)} · ${esc(u.rol_usuario)}</p><div class="space-y-3">${esCliente() ? `<button onclick="closeModal();switchView('orders')" class="w-full py-3 bg-gray-800 hover:bg-gray-700 rounded-xl font-bold text-sm">Mis pedidos</button>` : ''}${esAdmin() ? `<button onclick="closeModal();switchView('admin')" class="w-full py-3 bg-gray-800 hover:bg-gray-700 rounded-xl font-bold text-sm">Panel de administración</button>` : ''}<button onclick="logout()" class="w-full py-3 border border-gray-700 hover:bg-gray-800 rounded-xl font-bold text-sm">Cerrar sesión</button></div>`);
  }
  let preguntas = '';
  if (mode === 'register') {
    try { preguntasCache = preguntasCache || (await api('/auth/preguntas', { auth: false })).preguntas; }
    catch (e) { return toast(e.message, false); }
    preguntas = preguntasCache.map((q) => `<option value="${q.id_pregunta}">${esc(q.texto_pregunta)}</option>`).join('');
  }
  const F = {
    login: ['Iniciar sesión', 'Ingrese con su correo electrónico y contraseña.',
      inp('a-email', 'Correo electrónico', 'email', 'correo@ejemplo.com', 'autocomplete="email"') + inp('a-pass', 'Contraseña', 'password', '', 'autocomplete="current-password"'), 'Entrar'],
    register: ['Crear cuenta', 'Todos los campos son obligatorios.',
      inp('a-name', 'Nombre', 'text', '', 'autocomplete="name" maxlength="100"') + inp('a-email', 'Correo electrónico', 'email', 'correo@ejemplo.com', 'autocomplete="email" maxlength="120"') + inp('a-pass', 'Contraseña', 'password', '', 'autocomplete="new-password" maxlength="64"', PW_HELP) + inp('a-pass2', 'Confirmar contraseña', 'password', '', 'autocomplete="new-password" maxlength="64"') + sel('a-q', 'Pregunta personal', '<option value="">Seleccione una pregunta</option>' + preguntas) + inp('a-ans', 'Respuesta a la pregunta personal', 'text', '', 'autocomplete="off"', 'Mínimo 3 caracteres. No distingue mayúsculas ni espacios al inicio o al final.') + ACEPTA_HTML, 'Registrarme'],
    recover: ['Recuperar contraseña', 'Paso 1 de 2: ingrese su correo registrado.',
      inp('a-email', 'Correo electrónico', 'email', 'correo@ejemplo.com', 'autocomplete="email"'), 'Continuar'],
    recover2: ['Recuperar contraseña', 'Paso 2 de 2: responda su pregunta personal y defina una nueva contraseña.',
      `<p class="text-xs font-semibold text-gray-300 mb-1">Su pregunta personal</p><p class="mb-3 px-3 py-2.5 rounded-xl border border-gray-700 text-sm font-semibold">${esc(rec.pregunta)}</p>` + (rec.token ? '<p class="ok-note">✔ Respuesta verificada. Defina su nueva contraseña.</p>' : inp('a-ans', 'Respuesta', 'text', '', 'autocomplete="off"')) + inp('a-pass', 'Nueva contraseña', 'password', '', 'autocomplete="new-password" maxlength="64"', PW_HELP) + inp('a-pass2', 'Confirmar nueva contraseña', 'password', '', 'autocomplete="new-password" maxlength="64"'), 'Restablecer contraseña']
  }[mode];
  const note = authNote ? `<p role="status" class="ok-note">✔ ${esc(authNote)}</p>` : ''; authNote = '';
  const lk = (t, a) => `<button type="button" onclick="${a}" class="underline underline-offset-2 hover:text-white">${t}</button>`;
  showModal(`<h2 class="text-xl font-black mb-1 pr-10">${F[0]}</h2><p class="text-xs text-gray-400 mb-4">${F[1]}</p>${note}<form onsubmit="authSubmit(event,'${mode}')" novalidate>${F[2]}${errP}<button class="w-full py-3 bg-brand-orange hover:bg-brand-orangeHover rounded-xl font-bold text-sm">${F[3]}</button></form><div class="flex justify-between gap-3 text-xs text-gray-300 mt-4">${mode === 'login' ? lk('Crear cuenta', "openAuth('register',afterLogin)") + lk('¿Olvidaste tu contraseña?', "openAuth('recover',afterLogin)") : lk('Volver a iniciar sesión', "openAuth('login',afterLogin)")}</div>`);
}

async function authSubmit(e, mode) {
  e.preventDefault(); clearErrs();
  const btn = e.submitter || e.target.querySelector('button:not([type="button"])');
  const em = val('a-email').trim().toLowerCase(), pw = val('a-pass');
  await conCarga(btn, async () => {
    try {
      if (mode === 'register') {
        if (faltan(['a-name', 'a-email', 'a-pass', 'a-pass2', 'a-q', 'a-ans'])) return;
        if (!EMAIL_RE.test(em)) return ferr('a-email', 'El correo electrónico no tiene un formato válido');
        if (pwLargo(pw)) return ferr('a-pass', 'La contraseña puede tener máximo 64 caracteres');
        if (!pwOk(pw)) return ferr('a-pass', 'La contraseña debe tener entre 8 y 64 caracteres, con mayúscula, minúscula, número y carácter especial');
        if (pw !== val('a-pass2')) return ferr('a-pass2', 'Las contraseñas no coinciden');
        if (val('a-ans').trim().length < 3) return ferr('a-ans', 'La respuesta a la pregunta personal debe tener mínimo 3 caracteres');
        if (!$('a-acepta').checked) return ferr('a-acepta', 'Debe aceptar los Términos y condiciones y autorizar el tratamiento de sus datos para crear la cuenta');
        const r = await api('/auth/registro', { method: 'POST', auth: false, body: { nombre_usuario: val('a-name').trim(), correo_usuario: em, password_usuario: pw, id_pregunta: Number(val('a-q')), respuesta_usuario: val('a-ans') } });
        authNote = r.message; toast(r.message);
        await openAuth('login', afterLogin);
        $('a-email').value = em;
        return;
      }
      if (mode === 'recover') {
        if (faltan(['a-email'])) return;
        const r = await api('/auth/recuperar/pregunta', { method: 'POST', auth: false, body: { correo_usuario: em } });
        rec = { correo: r.correo_usuario, pregunta: r.texto_pregunta, token: '' };
        return openAuth('recover2', afterLogin);
      }
      if (mode === 'recover2') {
        if (faltan(rec.token ? ['a-pass', 'a-pass2'] : ['a-ans', 'a-pass', 'a-pass2'])) return;
        if (pwLargo(pw)) return ferr('a-pass', 'La contraseña puede tener máximo 64 caracteres');
        if (!pwOk(pw)) return ferr('a-pass', 'La contraseña debe tener entre 8 y 64 caracteres, con mayúscula, minúscula, número y carácter especial');
        if (pw !== val('a-pass2')) return ferr('a-pass2', 'Las contraseñas no coinciden');
        if (!rec.token) {
          try {
            const v = await api('/auth/recuperar/verificar', { method: 'POST', auth: false, body: { correo_usuario: rec.correo, respuesta_usuario: val('a-ans') } });
            rec.token = v.token_recuperacion;
          } catch (er) { return ferr('a-ans', er.message); }
        }
        const r = await api('/auth/recuperar/restablecer', { method: 'POST', auth: false, body: { token_recuperacion: rec.token, password_nueva: pw } });
        const correo = rec.correo; rec = { correo: '', pregunta: '', token: '' };
        authNote = r.message; toast(r.message);
        await openAuth('login', afterLogin);
        $('a-email').value = correo;
        return;
      }
      // login (HU 02)
      if (faltan(['a-email', 'a-pass'])) return;
      const r = await api('/auth/login', { method: 'POST', auth: false, body: { correo_usuario: em, password_usuario: pw } });
      await startSession(r);
    } catch (er) {
      if (er.status === 409 && mode === 'register') return ferr('a-email', er.message);
      if (mode === 'recover' && er.status !== 0) return ferr('a-email', er.message);
      formErr(er.message);
    }
  });
}

async function startSession(r) {
  Session.set({ token: r.token, usuario: r.usuario });
  closeModal(); updateNav();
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
  if (afterLogin && esCliente()) { afterLogin = false; return checkoutCart(); }
  afterLogin = false;
  if (r.redireccion === '/admin/tablero') switchView('admin'); else verProductos();
}

function logout() {
  Session.clear(); closeModal(); updateNav(); cargarCarrito();
  toast('Sesión cerrada');
  if (['admin', 'orders'].includes(vistaActual())) switchView('home');
}
onSesionInvalida = (msg) => {
  Session.clear(); updateNav(); cargarCarrito();
  toast(msg + '. Inicie sesión nuevamente', false);
  if (['admin', 'orders'].includes(vistaActual())) switchView('home');
};

/* ====================== Pago simulado y pedido (HU 06) ====================== */
// Métodos de pago: Tarjeta de crédito o débito y Nequi.
// Campos que pide cada método: los define el backend (GET /pedidos/resumen → campos_requeridos)
const soloDigitos = 'this.value=this.value.replace(/\\D/g,\'\')';
const CAMPO_UI = {
  numero_tarjeta: () => inp('p-numero_tarjeta', 'Número de tarjeta', 'text', '4111 1111 1111 1111', `inputmode="numeric" maxlength="23" autocomplete="off" oninput="this.value=this.value.replace(/\\D/g,'').slice(0,19).replace(/(\\d{4})(?=\\d)/g,'$1 ')"`, 'Entre 12 y 19 dígitos (American Express: 15).'),
  nombre_titular: () => inp('p-nombre_titular', 'Nombre del titular (como aparece en la tarjeta)', 'text', '', 'autocomplete="cc-name" maxlength="100"'),
  fecha_vencimiento: () => inp('p-fecha_vencimiento', 'Vencimiento (MM/AA)', 'text', '08/28', `inputmode="numeric" maxlength="5" autocomplete="off" oninput="let v=this.value.replace(/\\D/g,'').slice(0,4);this.value=v.length>2?v.slice(0,2)+'/'+v.slice(2):v"`),
  codigo_seguridad: () => inp('p-codigo_seguridad', 'Código de seguridad (CVV)', 'password', '', `inputmode="numeric" maxlength="4" autocomplete="off" oninput="${soloDigitos}"`, '3 dígitos, al respaldo de la tarjeta. En American Express son 4, al frente.'),
  numero_celular: () => inp('p-numero_celular', 'Celular asociado a Nequi', 'tel', '3001234567', `inputmode="numeric" maxlength="10" oninput="${soloDigitos}"`, '10 dígitos; empieza por 3.')
};
let metodos = [];

function showMethod(id) {
  clearErrs();
  const m = metodos.find((x) => String(x.id_metodo_pago) === String(id));
  $('c-box').innerHTML = m ? m.campos_requeridos.map((c) => (CAMPO_UI[c] ? CAMPO_UI[c]() : inp('p-' + c, c.replace(/_/g, ' ')))).join('') : '';
}

async function checkoutCart() {
  if (esAdmin()) return toast(MSG_ADMIN_COMPRA, false);
  if (!cart.items.length) return toast('Tu carrito está vacío', false);
  if (!usuario()) { toggleCartDrawer(false); toast('Inicia sesión para finalizar tu compra', false); return openAuth('login', true); }
  toggleCartDrawer(false);
  let r;
  try { r = (await api('/pedidos/resumen')).resumen; } catch (e) { return toast(e.message, false); }
  metodos = r.metodos_pago;
  showModal(`<h2 class="text-xl font-black mb-4 pr-10">Resumen del pedido</h2><div class="overflow-x-auto"><table class="w-full text-xs mb-2"><thead class="text-gray-400 text-left"><tr><th scope="col" class="py-1">Producto</th><th scope="col">Cant.</th><th scope="col" class="text-right">Valor unitario</th><th scope="col" class="text-right">Subtotal</th></tr></thead><tbody>${r.items.map((i) => `<tr class="border-t border-gray-800"><td class="py-1.5 pr-2">${esc(i.nombre_producto)}</td><td>${i.cantidad}</td><td class="text-right">${money(i.precio_unitario)}</td><td class="text-right">${money(i.subtotal)}</td></tr>`).join('')}</tbody></table></div><div class="flex justify-between font-black text-lg pt-2 mb-5 border-t border-gray-800"><span>Total a pagar</span><span class="text-brand-orange">${money(r.total_a_pagar)}</span></div><h3 class="font-bold text-sm mb-1">Envío y pago (simulado)</h3><p class="text-[11px] text-gray-400 mb-3">Pago de prueba: no se cobra dinero ni se guardan los datos de pago.</p><form onsubmit="payOrder(event)" novalidate>${inp('c-addr', 'Dirección de envío', 'text', 'Calle 10 #5-20, Palmira', 'autocomplete="street-address" maxlength="200"')}${sel('c-met', 'Método de pago', '<option value="">Seleccione un método de pago</option>' + metodos.map((m) => `<option value="${m.id_metodo_pago}">${esc(m.nombre_metodo)}</option>`).join(''), 'onchange="showMethod(this.value)"')}<div id="c-box"></div>${errP}<p class="text-[11px] text-gray-400 mb-3">Al pagar acepta los <button type="button" onclick="openLegal('terminos')" class="text-brand-teal underline">Términos y condiciones</button>. Tiene derecho de retracto dentro de los 5 días hábiles siguientes a la entrega (art. 47, Ley 1480 de 2011).</p><button class="w-full py-3 bg-brand-teal hover:bg-brand-tealHover text-black font-extrabold rounded-xl text-sm">Pagar ${money(r.total_a_pagar)}</button></form>`);
}

/* Mismas reglas que el backend (como en las tarjetas reales): número de 12 a 19 dígitos,
   American Express (34/37) de 15 con código de 4; las demás con código de 3; MM/AA con mes 01–12 y sin vencer. */
function errorTarjeta(numero, venc, codigo) {
  const n = String(numero).replace(/\D/g, ''), amex = /^3[47]/.test(n);
  if (n.length < 12 || n.length > 19) return ['p-numero_tarjeta', 'El número de tarjeta debe tener entre 12 y 19 dígitos'];
  if (amex && n.length !== 15) return ['p-numero_tarjeta', 'Las tarjetas American Express tienen 15 dígitos'];
  const f = String(venc).trim().match(/^(0[1-9]|1[0-2])\/(\d{2})$/);
  if (!f) return ['p-fecha_vencimiento', 'La fecha de vencimiento debe tener el formato MM/AA'];
  const hoy = new Date(), anio = 2000 + Number(f[2]), mes = Number(f[1]);
  if (anio < hoy.getFullYear() || (anio === hoy.getFullYear() && mes < hoy.getMonth() + 1)) return ['p-fecha_vencimiento', 'La tarjeta está vencida'];
  const c = String(codigo).trim();
  if (amex && !/^\d{4}$/.test(c)) return ['p-codigo_seguridad', 'El código de seguridad de American Express tiene 4 dígitos (al frente de la tarjeta)'];
  if (!amex && !/^\d{3}$/.test(c)) return ['p-codigo_seguridad', 'El código de seguridad debe tener 3 dígitos (al respaldo de la tarjeta)'];
  return null;
}

async function payOrder(e) {
  e.preventDefault(); clearErrs();
  const btn = e.submitter || e.target.querySelector('button');
  const m = metodos.find((x) => String(x.id_metodo_pago) === val('c-met'));
  if (!m) { faltan(['c-addr']); $('c-met-err').textContent = 'Seleccione un método de pago'; $('c-met').setAttribute('aria-invalid', 'true'); return formErr('Por favor seleccione un método de pago'); }
  if (faltan(['c-addr', ...m.campos_requeridos.map((c) => 'p-' + c)], 'Campo obligatorio')) return formErr('Por favor complete todos los datos requeridos para continuar');
  if (m.campos_requeridos.includes('numero_tarjeta')) {
    const e = errorTarjeta(val('p-numero_tarjeta'), val('p-fecha_vencimiento'), val('p-codigo_seguridad'));
    if (e) return ferr(e[0], e[1]);
  }
  const body = { id_metodo_pago: m.id_metodo_pago, direccion_envio: val('c-addr').trim() };
  m.campos_requeridos.forEach((c) => (body[c] = val('p-' + c).trim()));
  await conCarga(btn, async () => {
    try {
      const { pedido: o } = await api('/pedidos/pagar', { method: 'POST', body });
      await cargarCarrito();
      showModal(`<div class="text-center py-2"><div class="text-5xl mb-3" aria-hidden="true">✅</div><h2 class="text-xl font-black">¡Pago exitoso!</h2><p class="text-sm text-gray-300 mt-3">${esc(o.mensaje || 'Pago aprobado')}<br>Pedido No. <b>${o.numero_pedido}</b> · Factura <b>${numFactura(o.numero_pedido)}</b><br>Estado: ${esc(o.estado_pedido)} · Método: ${esc(o.metodo_pago)}<br>Total pagado: <b class="text-brand-orange">${money(o.total)}</b></p><p class="text-xs text-gray-400 mt-2">Envío a: ${esc(o.direccion_envio)}</p><div class="flex flex-col sm:flex-row gap-3 mt-5"><button onclick="openInvoice(${o.numero_pedido})" class="flex-1 py-3 border border-gray-700 hover:bg-gray-800 rounded-xl font-bold text-sm">Ver factura</button><button onclick="closeModal();verProductos()" class="flex-1 py-3 bg-brand-orange hover:bg-brand-orangeHover rounded-xl font-bold text-sm">Seguir comprando</button></div></div>`);
    } catch (er) {
      formErr(er.message);
      if (er.status === 409) cargarCarrito();
    }
  });
}

/* ====================== Mis pedidos y factura ====================== */
async function cargarPedidos() {
  const b = $('orders-body');
  // Altura mínima mientras carga para que el pie de página no aparezca de golpe
  b.style.minHeight = Math.max(b.offsetHeight, Math.round(window.innerHeight * 0.7)) + 'px';
  b.innerHTML = '<p class="text-gray-400 text-sm">Cargando…</p>';
  try {
    const { pedidos } = await api('/pedidos');
    b.innerHTML = pedidos.length ? `<div class="overflow-x-auto bg-gray-900 border border-gray-800 rounded-2xl"><table class="w-full text-sm"><thead class="text-xs text-gray-400 text-left"><tr><th scope="col" class="p-3">Pedido</th><th scope="col">Fecha</th><th scope="col">Estado</th><th scope="col" class="text-right">Total</th><th scope="col" class="p-3">Acciones</th></tr></thead><tbody>${pedidos.map((p) => `<tr class="border-t border-gray-800"><td class="p-3 font-bold">No. ${p.numero_pedido}</td><td>${esc(fecha(p.fecha_pedido))}</td><td><span class="text-xs font-bold px-2 py-1 rounded-md bg-brand-teal text-black">${esc(p.estado_pedido)}</span></td><td class="text-right font-bold">${money(p.total)}</td><td class="p-3"><div class="flex gap-3 text-xs font-bold"><button onclick="openOrder(${p.numero_pedido})" class="text-brand-teal underline">Ver detalle</button><button onclick="openInvoice(${p.numero_pedido})" class="text-brand-orange underline">Factura</button></div></td></tr>`).join('')}</tbody></table></div>`
      : vacioHtml('Aún no ha realizado pedidos', '<button onclick="verProductos()" class="mt-4 px-5 py-2.5 border border-brand-orange text-brand-orange rounded-xl text-sm font-bold">Ir al catálogo</button>');
  } catch (e) { b.innerHTML = vacioHtml(esc(e.message)); }
  b.style.minHeight = '';
}

const tablaItems = (items) => `<div class="overflow-x-auto"><table class="w-full text-xs mb-2"><thead class="text-gray-400 text-left"><tr><th scope="col" class="py-1">Producto</th><th scope="col">Cant.</th><th scope="col" class="text-right">Precio unitario</th><th scope="col" class="text-right">Subtotal</th></tr></thead><tbody>${items.map((i) => `<tr class="border-t border-gray-800"><td class="py-1.5 pr-2">${esc(i.nombre_producto)}</td><td>${i.cantidad}</td><td class="text-right">${money(i.precio_unitario)}</td><td class="text-right">${money(i.subtotal)}</td></tr>`).join('')}</tbody></table></div>`;

async function openOrder(n) {
  try {
    const { pedido: p } = await api('/pedidos/' + n);
    showModal(`<h2 class="text-xl font-black mb-1 pr-10">Pedido No. ${p.numero_pedido}</h2><p class="text-xs text-gray-400 mb-4">${esc(fecha(p.fecha_pedido))} · ${esc(p.estado_pedido)} · ${esc(p.metodo_pago)}</p><p class="text-sm mb-3"><b>Dirección de envío:</b> ${esc(p.direccion_envio)}</p>${tablaItems(p.items)}<div class="flex justify-between font-black text-lg pt-2 border-t border-gray-800"><span>Total</span><span class="text-brand-orange">${money(p.total)}</span></div><button onclick="openInvoice(${p.numero_pedido})" class="w-full mt-5 py-3 bg-brand-orange hover:bg-brand-orangeHover rounded-xl font-bold text-sm">Ver factura</button>`, 'max-w-2xl');
  } catch (e) { toast(e.message, false); }
}

async function openInvoice(n) {
  try {
    const { factura: f } = await api(`/pedidos/${n}/factura`);
    showModal(`<h2 class="text-xl font-black mb-3 pr-10">Factura ${esc(f.numero_factura)}</h2><div class="text-sm space-y-0.5 mb-4"><p><b>Pedido No.:</b> ${f.numero_pedido}</p><p><b>Fecha:</b> ${esc(fecha(f.fecha))}</p><p><b>Cliente:</b> ${esc(f.cliente.nombre_usuario)} (${esc(f.cliente.correo_usuario)})</p><p><b>Dirección de envío:</b> ${esc(f.direccion_envio)}</p><p><b>Método de pago:</b> ${esc(f.metodo_pago)}</p></div>${tablaItems(f.items)}<div class="flex justify-between font-black text-lg pt-2 border-t border-gray-800"><span>Total</span><span class="text-brand-orange">${money(f.total)}</span></div><div class="flex flex-col sm:flex-row gap-3 mt-5"><button onclick="descargarFactura(${f.numero_pedido},this)" class="flex-1 py-3 bg-brand-orange hover:bg-brand-orangeHover rounded-xl font-bold text-sm">Descargar factura (PDF)</button><button onclick="closeModal()" class="flex-1 py-3 border border-gray-700 hover:bg-gray-800 rounded-xl font-bold text-sm">Cerrar</button></div>`, 'max-w-2xl');
  } catch (e) { toast(e.message, false); }
}

async function descargarFactura(n, btn) {
  await conCarga(btn, async () => {
    try { const r = await api(`/pedidos/${n}/factura/pdf`, { raw: true }); descargarBlob({ blob: r.blob, nombre: `factura-${numFactura(n)}.pdf` }); }
    catch (e) { toast(e.message || 'No fue posible generar la factura. Inténtelo de nuevo', false); }
  });
}

/* ====================== Arranque ====================== */
document.addEventListener('keydown', (e) => { if (e.key === 'Escape') { closeModal(); closeProductModal(); toggleCartDrawer(false); } });
window.addEventListener('DOMContentLoaded', async () => {
  applyTheme(); refreshIcons();
  // Verifica que la sesión guardada siga vigente y actualiza rol/estado
  if (Session.token()) {
    try { const { usuario: u } = await api('/auth/perfil'); Session.set({ token: Session.token(), usuario: u }); }
    catch (e) { if (e.status === 0) {} }
  }
  updateNav();
  await Promise.all([cargarCategorias(), cargarCarrito()]);
  mostrarVista();
});
