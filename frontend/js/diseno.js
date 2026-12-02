/* ===== Bike Store – diseño 2026: bici 3D, animaciones y botones de desplazamiento =====
   Este archivo solo agrega efectos visuales; toda la lógica de la tienda sigue en tienda.js. */
const SIN_MOVIMIENTO = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

/* ---------- Atajos a categorías (abren el catálogo ya filtrado) ---------- */
async function goCategoria(nombre) {
  const s = $('filter-category');
  if (s.options.length < 2) await cargarCategorias();
  const op = [...s.options].find((o) => o.textContent.trim().toLowerCase() === nombre.toLowerCase());
  s.value = op ? op.value : '';
  $('search-input').value = '';
  switchView('catalog');
}

/* ---------- Cifras de la portada (salen del catálogo real) ---------- */
const MARCAS = ['Specialized', 'Trek', 'Giant', 'Scott', 'Cannondale', 'GW', 'Brompton', 'Mongoose', 'Giro', 'Bell', 'Fox', 'POC', 'Kask', 'Shimano', 'SRAM', 'Garmin', 'Wahoo', 'Continental', 'Maxxis', 'Schwalbe', 'Topeak', 'Lezyne', 'Abus'];
function contarHasta(el, fin) {
  if (SIN_MOVIMIENTO) { el.textContent = fin; return; }
  const t0 = performance.now(), dur = 1200;
  const paso = (t) => { const k = Math.min(1, (t - t0) / dur); el.textContent = Math.round(fin * (1 - Math.pow(1 - k, 3))); if (k < 1) requestAnimationFrame(paso); };
  requestAnimationFrame(paso);
}
async function cargarCifras() {
  try {
    const { productos } = await api('/catalogo', { auth: false });
    const porCat = {};
    productos.forEach((p) => { porCat[p.nombre_categoria] = (porCat[p.nombre_categoria] || 0) + 1; });
    const marcas = MARCAS.filter((m) => productos.some((p) => new RegExp('\\b' + m + '\\b', 'i').test(p.nombre_producto)));
    const cifras = { total: productos.length, categorias: Object.keys(porCat).length, marcas: marcas.length };
    document.querySelectorAll('[data-stat]').forEach((el) => contarHasta(el, cifras[el.dataset.stat] || 0));
    document.querySelectorAll('[data-cat]').forEach((el) => {
      const n = Object.entries(porCat).find(([k]) => k.toLowerCase() === el.dataset.cat.toLowerCase());
      el.textContent = n ? `${n[1]} productos` : '';
    });
  } catch (e) { /* el aviso de conexión ya lo muestra tienda.js */ }
}

/* ---------- Aparición suave al hacer scroll ---------- */
const revelador = ('IntersectionObserver' in window && !SIN_MOVIMIENTO)
  ? new IntersectionObserver((ents) => ents.forEach((e) => { if (e.isIntersecting) { e.target.classList.add('in'); revelador.unobserve(e.target); } }), { threshold: 0.12 })
  : null;
function prepararRevelado() {
  document.querySelectorAll('[data-reveal]:not(.in)').forEach((el) => (revelador ? revelador.observe(el) : el.classList.add('in')));
}

/* ---------- Inclinación 3D de las tarjetas de categoría y luz que sigue el puntero ---------- */
function activarInclinacion() {
  if (SIN_MOVIMIENTO || !window.matchMedia('(hover: hover)').matches) return;
  document.addEventListener('pointermove', (ev) => {
    const c = ev.target.closest && ev.target.closest('[data-tilt], .product-card');
    if (!c) return;
    const r = c.getBoundingClientRect(), x = (ev.clientX - r.left) / r.width, y = (ev.clientY - r.top) / r.height;
    c.style.setProperty('--mx', (x * 100).toFixed(1) + '%');
    c.style.setProperty('--my', (y * 100).toFixed(1) + '%');
    if (c.hasAttribute('data-tilt')) { c.style.setProperty('--rx', ((0.5 - y) * 12).toFixed(2) + 'deg'); c.style.setProperty('--ry', ((x - 0.5) * 14).toFixed(2) + 'deg'); }
  });
  document.addEventListener('pointerout', (ev) => {
    const c = ev.target.closest && ev.target.closest('[data-tilt]');
    if (c && !c.contains(ev.relatedTarget)) { c.style.setProperty('--rx', '0deg'); c.style.setProperty('--ry', '0deg'); }
  });
}

/* ---------- Botones flotantes para subir / bajar y barra de progreso ---------- */
function irArriba() { window.scrollTo({ top: 0, behavior: SIN_MOVIMIENTO ? 'auto' : 'smooth' }); }
function irAbajo() { window.scrollTo({ top: document.documentElement.scrollHeight, behavior: SIN_MOVIMIENTO ? 'auto' : 'smooth' }); }
function actualizarScroll() {
  const d = document.documentElement, max = d.scrollHeight - innerHeight, y = scrollY;
  const fab = $('scroll-fab'); if (!fab) return;
  const largo = max > 400;
  fab.classList.toggle('show-up', largo && y > 300);
  fab.classList.toggle('show-down', largo && y < max - 300);
  const prog = $('fab-prog'); if (prog) prog.style.strokeDashoffset = String(132 * (1 - (max > 0 ? y / max : 0)));
  $('site-header')?.classList.toggle('scrolled', y > 10);
}
let scrollPend = false;
window.addEventListener('scroll', () => { if (!scrollPend) { scrollPend = true; requestAnimationFrame(() => { scrollPend = false; actualizarScroll(); }); } }, { passive: true });
window.addEventListener('resize', actualizarScroll);

/* ---------- Bicicleta 3D (Three.js, armada con piezas simples) ---------- */
let bici = null;
function bikeColor(c, btn) {
  if (bici) bici.cuadro.color.set(c);
  document.querySelectorAll('.swatch').forEach((b) => { b.classList.toggle('is-on', b === btn); b.setAttribute('aria-pressed', String(b === btn)); });
}
function respaldoHero() {
  const img = $('hero-fallback'); $('hero-3d').classList.add('hidden');
  document.querySelector('.stage-ui')?.classList.add('hidden');
  img.src = assetUrl('/uploads/productos/ejemplo-bicicleta.png'); img.classList.remove('hidden');
}
function crearBici3D() {
  const cont = $('hero-3d');
  if (!cont) return;
  if (!window.THREE) return respaldoHero();
  let renderer;
  try { renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true }); } catch (e) { return respaldoHero(); }
  const T = THREE;
  renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 2));
  renderer.outputEncoding = T.sRGBEncoding;
  cont.appendChild(renderer.domElement);
  const escena = new T.Scene();
  const cam = new T.PerspectiveCamera(32, 1, 0.1, 100);
  cam.position.set(0, 1.4, 8.2); cam.lookAt(0, 0.75, 0);

  escena.add(new T.HemisphereLight(0xffffff, 0x223344, 0.85));
  const sol = new T.DirectionalLight(0xffffff, 0.9); sol.position.set(3, 6, 5); escena.add(sol);
  const luzNaranja = new T.PointLight(0xff5500, 1.4, 14); luzNaranja.position.set(-4, 2, 2); escena.add(luzNaranja);
  const luzTurquesa = new T.PointLight(0x00d1b2, 1.2, 14); luzTurquesa.position.set(4, 1, -2); escena.add(luzTurquesa);

  const cuadro = new T.MeshStandardMaterial({ color: 0xff5500, metalness: 0.45, roughness: 0.3 });
  const llanta = new T.MeshStandardMaterial({ color: 0x151515, roughness: 0.85 });
  const metal = new T.MeshStandardMaterial({ color: 0xd1d5db, metalness: 0.9, roughness: 0.25 });
  const negro = new T.MeshStandardMaterial({ color: 0x1f2937, metalness: 0.3, roughness: 0.6 });

  const g = new T.Group();
  const arriba = new T.Vector3(0, 1, 0);
  const tubo = (a, b, r, mat) => {
    const A = new T.Vector3(...a), B = new T.Vector3(...b), dir = B.clone().sub(A);
    const m = new T.Mesh(new T.CylinderGeometry(r, r, dir.length(), 14), mat);
    m.position.copy(A).add(dir.multiplyScalar(0.5));
    m.quaternion.setFromUnitVectors(arriba, B.clone().sub(A).normalize());
    g.add(m); return m;
  };
  const rueda = (x) => {
    const w = new T.Group(); w.position.set(x, 0, 0);
    w.add(new T.Mesh(new T.TorusGeometry(1, 0.075, 16, 64), llanta));
    w.add(new T.Mesh(new T.TorusGeometry(0.91, 0.03, 10, 64), metal));
    for (let i = 0; i < 18; i++) {
      const ang = (i / 18) * Math.PI * 2, z = i % 2 ? 0.05 : -0.05;
      const A = new T.Vector3(0, 0, z), B = new T.Vector3(Math.cos(ang) * 0.9, Math.sin(ang) * 0.9, 0), dir = B.clone().sub(A);
      const r = new T.Mesh(new T.CylinderGeometry(0.007, 0.007, dir.length(), 4), metal);
      r.position.copy(A).add(dir.clone().multiplyScalar(0.5)); r.quaternion.setFromUnitVectors(arriba, dir.normalize()); w.add(r);
    }
    const buje = new T.Mesh(new T.CylinderGeometry(0.07, 0.07, 0.2, 16), metal); buje.rotation.x = Math.PI / 2; w.add(buje);
    g.add(w); return w;
  };
  const R = [-1.6, 0, 0], F = [1.6, 0, 0], BB = [-0.1, -0.15, 0], ST = [-0.55, 1.4, 0], HT = [0.95, 1.38, 0], HB = [1.08, 0.95, 0];
  const ruedaT = rueda(R[0]), ruedaD = rueda(F[0]);
  tubo(ST, HT, 0.055, cuadro); tubo(BB, HB, 0.07, cuadro); tubo(BB, ST, 0.06, cuadro); tubo(HB, HT, 0.075, cuadro);
  [-0.11, 0.11].forEach((z) => {
    tubo(BB, [R[0], 0, z], 0.035, cuadro); tubo([ST[0] + 0.03, ST[1] - 0.12, 0], [R[0], 0, z], 0.03, cuadro);
    tubo(HB, [F[0], 0, z], 0.035, cuadro);
  });
  tubo(ST, [-0.64, 1.78, 0], 0.035, metal);
  const sillin = new T.Mesh(new T.SphereGeometry(0.2, 20, 12), negro); sillin.scale.set(1.6, 0.35, 0.65); sillin.position.set(-0.68, 1.84, 0); g.add(sillin);
  tubo(HT, [0.9, 1.7, 0], 0.04, metal); tubo([0.9, 1.7, 0], [1.15, 1.72, 0], 0.035, metal);
  const manubrio = tubo([1.15, 1.72, -0.48], [1.15, 1.72, 0.48], 0.025, metal);
  [-0.42, 0.42].forEach((z) => tubo([1.15, 1.72, z - 0.07], [1.15, 1.72, z + 0.07], 0.04, negro));
  const plato = new T.Mesh(new T.TorusGeometry(0.3, 0.025, 8, 40), metal); plato.position.set(BB[0], BB[1], 0.14); g.add(plato);
  const pinon = new T.Mesh(new T.TorusGeometry(0.13, 0.02, 8, 28), metal); pinon.position.set(R[0], 0, 0.14); g.add(pinon);
  tubo([BB[0], BB[1] + 0.3, 0.14], [R[0], 0.13, 0.14], 0.012, negro); tubo([BB[0], BB[1] - 0.3, 0.14], [R[0], -0.13, 0.14], 0.012, negro);
  const biela = new T.Group(); biela.position.set(BB[0], BB[1], 0); g.add(biela);
  const brazo = (z, s) => { const b = new T.Mesh(new T.BoxGeometry(0.06, 0.42, 0.04), metal); b.position.set(0, 0.21 * s, z); biela.add(b);
    const p = new T.Mesh(new T.BoxGeometry(0.2, 0.05, 0.12), negro); p.position.set(0, 0.42 * s, z + (z > 0 ? 0.06 : -0.06)); biela.add(p); };
  brazo(0.2, 1); brazo(-0.2, -1);

  // sombra suave en el piso
  const lienzo = document.createElement('canvas'); lienzo.width = lienzo.height = 128;
  const cx = lienzo.getContext('2d'), grd = cx.createRadialGradient(64, 64, 0, 64, 64, 64);
  grd.addColorStop(0, 'rgba(0,0,0,0.45)'); grd.addColorStop(1, 'rgba(0,0,0,0)'); cx.fillStyle = grd; cx.fillRect(0, 0, 128, 128);
  const sombra = new T.Mesh(new T.PlaneGeometry(5, 1.6), new T.MeshBasicMaterial({ map: new T.CanvasTexture(lienzo), transparent: true, depthWrite: false }));
  sombra.rotation.x = -Math.PI / 2; sombra.position.y = -1.12; escena.add(sombra);

  g.position.y = 0.1; escena.add(g);
  bici = { cuadro };

  // Girar arrastrando con mouse o dedo
  let arrastrando = false, x0 = 0, rotY = -0.5, objetivo = -0.5, inclin = 0, ultimo = performance.now();
  cont.addEventListener('pointerdown', (e) => { arrastrando = true; x0 = e.clientX; cont.setPointerCapture(e.pointerId); cont.classList.add('grabbing'); });
  cont.addEventListener('pointermove', (e) => { if (!arrastrando) return; objetivo += (e.clientX - x0) * 0.01; x0 = e.clientX; ultimo = performance.now(); });
  const soltar = () => { arrastrando = false; cont.classList.remove('grabbing'); ultimo = performance.now(); };
  cont.addEventListener('pointerup', soltar); cont.addEventListener('pointercancel', soltar);
  cont.style.touchAction = 'pan-y';

  const ajustar = () => { const w = cont.clientWidth, h = cont.clientHeight; if (!w || !h) return; renderer.setSize(w, h, false); cam.aspect = w / h;
    // distancia de la cámara para que la bici (≈6 de ancho y 3.6 de alto) quepa completa
    cam.position.z = Math.max(3.6, 6.2 / cam.aspect) / (2 * Math.tan(T.MathUtils.degToRad(cam.fov / 2))); cam.updateProjectionMatrix(); };
  new ResizeObserver(ajustar).observe(cont); ajustar();

  let visible = true;
  new IntersectionObserver((e) => { visible = e[0].isIntersecting; }).observe(cont);
  const reloj = new T.Clock();
  (function cuadroAnim() {
    requestAnimationFrame(cuadroAnim);
    if (!visible || document.hidden || !cont.offsetParent) return;
    const dt = Math.min(reloj.getDelta(), 0.05), t = reloj.elapsedTime;
    if (!SIN_MOVIMIENTO) {
      if (!arrastrando && performance.now() - ultimo > 1500) objetivo += dt * 0.35;
      ruedaT.rotation.z -= dt * 3; ruedaD.rotation.z -= dt * 3; biela.rotation.z -= dt * 1.6;
      g.position.y = 0.1 + Math.sin(t * 1.4) * 0.06; inclin = Math.sin(t * 0.7) * 0.04;
    }
    rotY += (objetivo - rotY) * 0.08;
    g.rotation.set(inclin, rotY, 0);
    renderer.render(escena, cam);
  })();
}

document.addEventListener('DOMContentLoaded', () => {
  crearBici3D();
  cargarCifras();
  prepararRevelado();
  activarInclinacion();
  actualizarScroll();
  // Al cambiar de vista o cargar más productos cambia el alto de la página
  new MutationObserver(() => { prepararRevelado(); actualizarScroll(); }).observe($('main'), { childList: true, subtree: true });
  window.addEventListener('hashchange', () => setTimeout(actualizarScroll, 60));
});
