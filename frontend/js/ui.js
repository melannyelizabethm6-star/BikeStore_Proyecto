/* ===== Bike Store – utilidades de interfaz (tomadas del prototipo visual) ===== */
const $ = (id) => document.getElementById(id);
const money = (n) => '$' + String(Math.round(Number(n) || 0)).replace(/\B(?=(\d{3})+(?!\d))/g, '.');
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const fecha = (s) => (s ? String(s).replace('T', ' ').slice(0, 16) : '');
const numFactura = (n) => 'FAC-' + String(n).padStart(6, '0');
const refreshIcons = () => { try { window.lucide && lucide.createIcons(); } catch (e) {} };

function toast(m, ok = true) {
  const t = document.createElement('div');
  t.setAttribute('role', 'status');
  t.className = 'fixed bottom-6 left-1/2 -translate-x-1/2 z-[70] px-5 py-3 rounded-xl text-sm font-semibold shadow-xl max-w-[90vw] text-center ' + (ok ? 'bg-brand-teal text-black' : 'bg-red-600 text-white');
  t.textContent = m;
  document.body.appendChild(t);
  setTimeout(() => t.remove(), 3500);
}

/* --- Modal genérico accesible --- */
let lastFocus = null;
function showModal(h, ancho = 'max-w-lg') {
  const r = $('modal-root');
  if (!r.firstElementChild) lastFocus = document.activeElement;
  r.innerHTML = `<div class="fixed inset-0 z-[60] bg-black/70 backdrop-blur-md flex items-center justify-center p-4 overflow-y-auto" role="dialog" aria-modal="true"><div class="bg-gray-900 border border-gray-800 rounded-3xl w-full ${ancho} relative shadow-2xl overflow-hidden"><div class="modal-scroll relative max-h-[90vh] overflow-y-auto p-6 custom-scrollbar"><button type="button" onclick="closeModal()" aria-label="Cerrar" class="absolute top-4 right-4 w-10 h-10 text-gray-300 hover:text-white bg-gray-800 rounded-full">✕</button>${h}</div></div></div>`;
  const d = r.firstElementChild, t = d.querySelector('h2');
  if (t) { t.id = 'modal-title'; d.setAttribute('aria-labelledby', 'modal-title'); }
  d.addEventListener('keydown', trapTab);
  const f = d.querySelector('input,select,textarea') || d.querySelector('button:not([aria-label="Cerrar"])') || d.querySelector('button');
  if (f) f.focus();
}
function trapTab(e) {
  if (e.key !== 'Tab') return;
  const l = [...e.currentTarget.querySelectorAll('button,a[href],input,select,textarea')].filter((x) => !x.disabled && x.offsetParent !== null);
  if (!l.length) return;
  const a = l[0], z = l[l.length - 1];
  if (e.shiftKey && document.activeElement === a) { e.preventDefault(); z.focus(); }
  else if (!e.shiftKey && document.activeElement === z) { e.preventDefault(); a.focus(); }
}
function closeModal() {
  const r = $('modal-root'), had = !!r.firstElementChild;
  r.innerHTML = '';
  if (had && lastFocus && lastFocus.focus) try { lastFocus.focus(); } catch (e) {}
}
function confirmBox(pregunta, txtOk, accion) {
  window.__confirmAccion = accion;
  showModal(`<h2 class="text-lg font-black mb-5 pr-10">${pregunta}</h2><div class="flex gap-3"><button onclick="closeModal()" class="flex-1 py-3 border border-gray-700 hover:bg-gray-800 rounded-xl font-bold text-sm">Cancelar</button><button onclick="closeModal();window.__confirmAccion()" class="flex-1 py-3 bg-brand-orange hover:bg-brand-orangeHover rounded-xl font-bold text-sm">${txtOk}</button></div>`);
}

/* --- Campos de formulario --- */
const EYE = '<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/></svg>';
const EYEOFF = '<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17.9 17.9A10.1 10.1 0 0 1 12 19c-6.5 0-10-7-10-7a18 18 0 0 1 5.1-5.9M9.9 5.2A9.7 9.7 0 0 1 12 5c6.5 0 10 7 10 7a18 18 0 0 1-2.2 3.2M14.1 14.1a3 3 0 1 1-4.2-4.2M2 2l20 20"/></svg>';
function togglePass(id, b) {
  const i = $(id), show = i.type === 'password';
  i.type = show ? 'text' : 'password';
  b.innerHTML = show ? EYEOFF : EYE;
  b.setAttribute('aria-label', show ? 'Ocultar contraseña' : 'Mostrar contraseña');
  b.setAttribute('aria-pressed', show);
}
const IC = 'w-full bg-gray-950 border border-gray-700 rounded-xl px-3 py-2.5 text-sm text-white';
const FI = 'bg-gray-800 border border-gray-700 rounded-xl px-3 py-2 text-xs text-white block';
const slot = (id) => `<p id="${id}-err" class="field-err" aria-live="polite"></p>`;
function inp(id, l, t = 'text', ph = '', x = '', help = '') {
  const lb = `<label class="block text-xs font-semibold text-gray-300 mb-1" for="${id}">${l}</label>`;
  const h = help ? `<p id="${id}-help" class="text-[11px] text-gray-400 mt-1">${help}</p>` : '';
  if (t === 'password') {
    return `<div class="mb-3">${lb}<div class="relative"><input id="${id}" type="password" placeholder="${ph}" ${x} class="${IC} pr-12"><button type="button" onclick="togglePass('${id}',this)" aria-label="Mostrar contraseña" aria-pressed="false" class="absolute inset-y-0 right-1 my-auto h-9 w-9 flex items-center justify-center text-gray-400 hover:text-white rounded-lg">${EYE}</button></div>${h}${slot(id)}</div>`;
  }
  return `<div class="mb-3">${lb}<input id="${id}" type="${t}" placeholder="${ph}" ${x} class="${IC}">${h}${slot(id)}</div>`;
}
const sel = (id, l, o, x = '') => `<div class="mb-3"><label class="block text-xs font-semibold text-gray-300 mb-1" for="${id}">${l}</label><select id="${id}" ${x} class="${IC}">${o}</select>${slot(id)}</div>`;
const errP = '<p id="form-err" role="alert" class="field-err form-err"></p>';
function clearErrs() {
  document.querySelectorAll('#modal-root .field-err').forEach((e) => (e.textContent = ''));
  document.querySelectorAll('#modal-root [aria-invalid]').forEach((i) => i.removeAttribute('aria-invalid'));
}
function ferr(id, m) {
  clearErrs();
  const e = $(id + '-err'), i = $(id);
  if (e) e.textContent = m;
  if (i) { i.setAttribute('aria-invalid', 'true'); i.setAttribute('aria-describedby', id + '-err'); i.focus(); }
  return false;
}
const formErr = (m) => { const e = $('form-err'); if (e) e.textContent = m; };
const val = (id) => ($(id) ? $(id).value : '');

/** Marca los campos vacíos; devuelve true si falta alguno */
function faltan(ids, msg = 'Por favor complete todos los datos requeridos para continuar') {
  const miss = ids.filter((i) => !val(i).trim());
  miss.forEach((i) => { $(i + '-err').textContent = msg; $(i).setAttribute('aria-invalid', 'true'); });
  if (miss.length) $(miss[0]).focus();
  return miss.length > 0;
}

/** Botón en estado "cargando" mientras corre una promesa */
async function conCarga(btn, fn) {
  if (!btn) return fn();
  const txt = btn.innerHTML;
  btn.disabled = true; btn.innerHTML = 'Procesando…';
  try { return await fn(); } finally { if (btn.isConnected) { btn.disabled = false; btn.innerHTML = txt; } }
}

function descargarBlob({ blob, nombre }) {
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = nombre;
  document.body.appendChild(a); a.click(); a.remove();
  setTimeout(() => URL.revokeObjectURL(a.href), 5000);
}
function abrirBlob({ blob }) {
  const url = URL.createObjectURL(blob);
  const w = window.open(url, '_blank');
  if (!w) descargarBlob({ blob, nombre: 'documento.pdf' });
  setTimeout(() => URL.revokeObjectURL(url), 60000);
}

/* --- Tema claro / oscuro --- */
function applyTheme() {
  const dark = document.documentElement.classList.contains('dark');
  const sun = $('theme-icon-sun'), moon = $('theme-icon-moon');
  if (sun && moon) { sun.classList.toggle('hidden', dark); moon.classList.toggle('hidden', !dark); }
}
function toggleTheme() {
  const dark = document.documentElement.classList.toggle('dark');
  try { localStorage.setItem('bs_theme', dark ? 'dark' : 'light'); } catch (e) {}
  applyTheme();
}
