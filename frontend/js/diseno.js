/* ===== Bike Store – diseño: portada, menú, filtros laterales y botones subir/bajar =====
   Este archivo solo maneja la parte visual; la lógica de la tienda sigue en tienda.js. */
const SIN_MOVIMIENTO = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
let porCategoria = {}; // cantidad de productos por categoría (para las tarjetas y los filtros)
let precioMax = 0;     // precio más alto del catálogo (tope de la barra de precio)

/* ---------- Menú de celular ---------- */
function toggleMenu(abrir) {
  const m = $('mobile-menu'), b = $('menu-btn');
  const open = typeof abrir === 'boolean' ? abrir : m.classList.contains('hidden');
  m.classList.toggle('hidden', !open);
  b.setAttribute('aria-expanded', String(open));
}

/* ---------- Buscador de la cabecera ---------- */
function buscarCabecera(ev) {
  ev.preventDefault();
  $('search-input').value = $('header-search').value.trim();
  $('filter-category').value = ''; // la búsqueda de la cabecera es en toda la tienda
  if (location.hash === '#catalogo') cargarCatalogo(); else switchView('catalog');
}
// En celular el buscador está dentro de los filtros: se abren antes de enfocarlo
function focusSearch() {
  switchView('catalog');
  toggleFiltros(true);
  setTimeout(() => $('search-input').focus(), 80);
}

/* ---------- Atajos a categorías (abren el catálogo ya filtrado) ---------- */
async function goCategoria(nombre) {
  const s = $('filter-category');
  if (s.options.length < 2) await cargarCategorias();
  const op = [...s.options].find((o) => o.textContent.trim().toLowerCase() === nombre.toLowerCase());
  limpiarFiltros(); // la categoría del menú muestra todos sus productos (sin búsqueda ni precio anteriores)
  s.value = op ? op.value : '';
  if (location.hash === '#catalogo') { cargarCatalogo(); window.scrollTo({ top: 0, behavior: SIN_MOVIMIENTO ? 'auto' : 'smooth' }); } else switchView('catalog');
}

/* ---------- Portada: mensajes que cambian solos ---------- */
let slide = 0, slideTimer = null;
function verSlide(i) {
  const s = document.querySelectorAll('.hero-slide'), d = document.querySelectorAll('.hero-dots button');
  if (!s.length) return;
  slide = (i + s.length) % s.length;
  s.forEach((el, k) => { el.classList.toggle('is-on', k === slide); el.toggleAttribute('inert', k !== slide); });
  d.forEach((el, k) => { el.classList.toggle('is-on', k === slide); el.setAttribute('aria-pressed', String(k === slide)); });
  reiniciarSlides();
}
function reiniciarSlides() {
  clearInterval(slideTimer);
  if (!SIN_MOVIMIENTO) slideTimer = setInterval(() => { if (!document.hidden) verSlide(slide + 1); }, 6000);
}

/* ---------- Categorías: cantidad e imagen del primer producto ---------- */
async function cargarResumen() {
  try {
    const { productos } = await api('/catalogo', { auth: false });
    porCategoria = {};
    const foto = {};
    productos.forEach((p) => {
      porCategoria[p.nombre_categoria] = (porCategoria[p.nombre_categoria] || 0) + 1;
      catDe[p.id_producto] = p.nombre_categoria;
      if (!foto[p.nombre_categoria] && p.imagen_url) foto[p.nombre_categoria] = p.imagen_url;
    });
    const mayor = Math.max(0, ...productos.map((p) => Number(p.precio_producto) || 0));
    precioMax = Math.max(500000, Math.ceil(mayor / 500000) * 500000);
    const buscar = (obj, k) => Object.entries(obj).find(([n]) => n.toLowerCase() === k.toLowerCase());
    document.querySelectorAll('[data-cat]').forEach((el) => { const n = buscar(porCategoria, el.dataset.cat); el.textContent = n ? `${n[1]} productos` : ''; });
    document.querySelectorAll('[data-catimg]').forEach((el) => {
      const f = buscar(foto, el.dataset.catimg); if (!f) return;
      const img = new Image(); img.alt = ''; img.src = assetUrl(f[1], f[0]);
      img.onload = () => { el.innerHTML = ''; el.appendChild(img); };
    });
    pintarFiltros();
    if ($('cart-items-container')?.children.length) updateCartUI(); // fotos del carrito con su categoría
  } catch (e) { /* el aviso de conexión ya lo muestra tienda.js */ }
}

/* ---------- Filtros laterales (usan los mismos select de siempre) ---------- */
function toggleFiltros(abrir) {
  const f = $('filtros'), b = $('filtros-btn');
  const open = typeof abrir === 'boolean' ? abrir : !f.classList.contains('open');
  f.classList.toggle('open', open);
  b.setAttribute('aria-expanded', String(open));
}
function opcionesRadio(selId, nombre, conteo) {
  const s = $(selId);
  return [...s.options].map((o) => {
    const txt = o.value ? o.textContent : 'Todas';
    const n = conteo && o.value ? conteo[o.textContent] : null;
    return `<label class="f-opt"><input type="radio" name="${nombre}" value="${esc(o.value)}" ${s.value === o.value ? 'checked' : ''} onchange="elegirFiltro('${selId}',this.value)"><span>${esc(txt)}</span>${n != null ? `<small>${n}</small>` : ''}</label>`;
  }).join('');
}
function pintarFiltros() {
  if (!$('f-cats')) return;
  $('f-cats').innerHTML = opcionesRadio('filter-category', 'f-cat', porCategoria);
  pintarPrecio();
}

/* ---------- Barra de precio (mínimo y máximo); escribe en el mismo select de siempre ---------- */
const PASO_PRECIO = 50000;
function pintarPrecio() {
  const box = $('f-precios'); if (!box || !precioMax) return;
  if (!box.querySelector('.f-range')) {
    box.innerHTML = `<div class="f-range"><div class="f-track"><span class="f-fill" id="p-fill"></span></div>
      <input type="range" id="p-min" min="0" max="${precioMax}" step="${PASO_PRECIO}" aria-label="Precio mínimo" oninput="moverPrecio('min')" onchange="aplicarPrecio()">
      <input type="range" id="p-max" min="0" max="${precioMax}" step="${PASO_PRECIO}" aria-label="Precio máximo" oninput="moverPrecio('max')" onchange="aplicarPrecio()"></div>
      <div class="f-range-vals"><span id="p-min-txt"></span><span id="p-max-txt"></span></div>`;
  }
  const [a, b] = ($('filter-price').value || '-').split('-');
  $('p-min').value = a ? Number(a) : 0;
  $('p-max').value = b ? Number(b) : precioMax;
  moverPrecio();
}
function moverPrecio(cual) {
  const mi = $('p-min'), ma = $('p-max');
  if (Number(mi.value) > Number(ma.value) - PASO_PRECIO) {
    if (cual === 'min') mi.value = Number(ma.value) - PASO_PRECIO; else ma.value = Number(mi.value) + PASO_PRECIO;
  }
  const x = (Number(mi.value) / precioMax) * 100, y = (Number(ma.value) / precioMax) * 100;
  $('p-fill').style.left = x + '%'; $('p-fill').style.width = (y - x) + '%';
  $('p-min-txt').textContent = money(Number(mi.value));
  $('p-max-txt').textContent = money(Number(ma.value)) + (Number(ma.value) >= precioMax ? '+' : '');
}
function aplicarPrecio() {
  const min = Number($('p-min').value), max = Number($('p-max').value);
  const valor = min === 0 && max >= precioMax ? '' : `${min}-${max >= precioMax ? '' : max}`;
  const s = $('filter-price');
  if (valor && ![...s.options].some((o) => o.value === valor)) {
    [...s.options].filter((o) => o.dataset.barra).forEach((o) => o.remove());
    const o = new Option(`${money(min)} – ${money(max)}`, valor); o.dataset.barra = '1'; s.add(o);
  }
  s.value = valor; applyFilters();
}
function elegirFiltro(selId, valor) { $(selId).value = valor; applyFilters(); }
function actualizarEncabezado() {
  const s = $('filter-category'), cat = s.value ? s.options[s.selectedIndex].textContent : '';
  $('catalog-title').textContent = cat || 'Productos';
  $('catalog-sub').textContent = cat ? `Todo en ${cat.toLowerCase()}, con precio y unidades disponibles.` : 'Explora toda nuestra gama y filtra según tu necesidad.';
  $('crumb-cat').textContent = cat ? '›  ' + cat : '';
  document.querySelectorAll('[data-catnav]').forEach((b) => {
    const on = location.hash === '#catalogo' && b.dataset.catnav.toLowerCase() === cat.toLowerCase();
    b.classList.toggle('is-cat', on);
    if (on) b.setAttribute('aria-current', 'page'); else b.removeAttribute('aria-current');
  });
  // "Productos" queda marcado solo cuando se ven todos (sin categoría)
  ['nav-catalog', 'mnav-catalog'].forEach((id) => {
    const b = $(id); if (!b) return;
    const on = location.hash === '#catalogo' && !cat;
    if (on) b.setAttribute('aria-current', 'page'); else b.removeAttribute('aria-current');
    if (id === 'nav-catalog') b.classList.toggle('text-brand-orange', on);
  });
}
// Cada vez que se carga el catálogo se actualizan los filtros y el título
const cargarCatalogoBase = cargarCatalogo;
cargarCatalogo = async function () { pintarFiltros(); actualizarEncabezado(); $('header-search').value = $('search-input').value; return cargarCatalogoBase.apply(this, arguments); };

/* ---------- Cantidad en el detalle del producto ---------- */
function pasoCantidad(d) {
  const i = $('d-qty'); if (!i) return;
  const max = Number(i.max) || 1;
  i.value = Math.min(max, Math.max(1, (Number(i.value) || 1) + d));
}

/* ---------- Botones flotantes para subir / bajar ---------- */
function irArriba() { window.scrollTo({ top: 0, behavior: SIN_MOVIMIENTO ? 'auto' : 'smooth' }); }
function irAbajo() { window.scrollTo({ top: document.documentElement.scrollHeight, behavior: SIN_MOVIMIENTO ? 'auto' : 'smooth' }); }
function actualizarScroll() {
  const max = document.documentElement.scrollHeight - innerHeight, y = scrollY;
  const fab = $('scroll-fab'); if (!fab) return;
  const largo = max > 400;
  fab.classList.toggle('show-up', largo && y > 300);
  fab.classList.toggle('show-down', largo && y < max - 300);
  const prog = $('fab-prog'); if (prog) prog.style.strokeDashoffset = String(132 * (1 - (max > 0 ? y / max : 0)));
  $('site-header')?.classList.toggle('scrolled', y > 10);
}
function quitarCarga() {
  const l = $('bs-loader'); if (!l || l.classList.contains('ld-fin')) return;
  l.classList.add('ld-fin'); l.setAttribute('aria-busy', 'false');
  setTimeout(() => l.remove(), 600);
}
let scrollPend = false;
window.addEventListener('scroll', () => { if (!scrollPend) { scrollPend = true; requestAnimationFrame(() => { scrollPend = false; actualizarScroll(); }); } }, { passive: true });
window.addEventListener('resize', actualizarScroll);

document.addEventListener('DOMContentLoaded', () => {
  verSlide(0);
  const resumen = cargarResumen();
  // Pantalla de carga: se quita cuando la página y los productos están listos (mín. 1,2 s, máx. 8 s)
  const t0 = Date.now(), cargada = new Promise((r) => (document.readyState === 'complete' ? r() : window.addEventListener('load', r, { once: true })));
  Promise.race([Promise.all([resumen, cargada]), new Promise((r) => setTimeout(r, 8000))])
    .then(() => setTimeout(quitarCarga, Math.max(0, 1200 - (Date.now() - t0))));
  actualizarScroll();
  new MutationObserver(actualizarScroll).observe($('main'), { childList: true, subtree: true });
  // Cuando tienda.js llena las categorías, se pintan los filtros
  new MutationObserver(pintarFiltros).observe($('filter-category'), { childList: true });
  window.addEventListener('hashchange', () => { toggleMenu(false); if (location.hash !== '#catalogo') actualizarEncabezado(); setTimeout(actualizarScroll, 60); });
});
