/* ===== Bike Store – cliente de la API REST (backend Express en /api) ===== */
// Si la página la sirve el propio backend (puerto 3000) se usa la misma ruta.
// En cualquier otro caso (abrir el archivo, Live Server :5500, otro puerto) se apunta
// al backend local. Se puede forzar otra URL con window.BIKESTORE_API antes de cargar este archivo.
const BACKEND_URL = window.BIKESTORE_API || 'http://localhost:3000';
const API_ORIGIN = (/^https?:$/.test(location.protocol) && location.port === '3000') ? '' : BACKEND_URL;
const API_BASE = API_ORIGIN + '/api';
// Las imágenes de ejemplo del backend se muestran con las del diseño (carpeta img/productos del frontend).
// Los repuestos tienen su propia imagen de ejemplo; catDe guarda la categoría de cada producto.
const catDe = {};
const assetUrl = (u, cat) => {
  if (!u) return '';
  if (/^https?:\/\//.test(u)) return u;
  const m = /uploads\/productos\/ejemplo-(\w+)\.png$/.exec(u);
  if (m) return `img/productos/ejemplo-${String(cat || '').toLowerCase() === 'repuestos' ? 'repuesto' : m[1]}.png`;
  return API_ORIGIN + u;
};

const Session = {
  KEY: 'bs_session',
  get() { try { return JSON.parse(localStorage.getItem(this.KEY)) || null; } catch (e) { return null; } },
  set(s) { try { localStorage.setItem(this.KEY, JSON.stringify(s)); } catch (e) {} },
  clear() { try { localStorage.removeItem(this.KEY); } catch (e) {} },
  token() { const s = this.get(); return s && s.token; },
  user() { const s = this.get(); return s && s.usuario; }
};

class ApiError extends Error {
  constructor(message, status) { super(message); this.status = status; }
}

/**
 * Llama a la API. body: objeto (se envía JSON) o FormData (multipart).
 * Devuelve el JSON de respuesta, o un Blob si raw=true y la respuesta no es JSON.
 */
async function api(path, { method = 'GET', body, auth = true, raw = false } = {}) {
  const headers = {};
  const t = Session.token();
  if (auth && t) headers.Authorization = 'Bearer ' + t;
  let payload;
  if (body instanceof FormData) payload = body;
  else if (body !== undefined) { headers['Content-Type'] = 'application/json'; payload = JSON.stringify(body); }

  let res;
  try {
    res = await fetch(API_BASE + path, { method, headers, body: payload });
  } catch (e) {
    showOffline(true);
    throw new ApiError('No fue posible conectar con el servidor. Verifique que el backend esté encendido.', 0);
  }
  showOffline(false);

  const tipo = res.headers.get('Content-Type') || '';
  if (raw && res.ok && !tipo.includes('application/json')) {
    return { blob: await res.blob(), nombre: nombreArchivo(res) };
  }
  let data = null;
  try { data = await res.json(); } catch (e) { data = null; }
  if (!res.ok || (data && data.ok === false)) {
    const msg = (data && data.message) || 'Ocurrió un error inesperado. Intente nuevamente';
    // Sesión vencida o cuenta inactiva: se cierra la sesión local
    if (auth && t && (res.status === 401 || (res.status === 403 && /inactiva/i.test(msg)))) onSesionInvalida(msg);
    throw new ApiError(msg, res.status);
  }
  return data;
}

function nombreArchivo(res) {
  const cd = res.headers.get('Content-Disposition') || '';
  const m = cd.match(/filename="?([^";]+)"?/i);
  return m ? m[1] : 'archivo';
}

function showOffline(on) {
  const b = document.getElementById('api-offline');
  if (!b) return;
  b.textContent = on ? 'Sin conexión con el servidor de Bike Store. Encienda el backend (npm run dev) y recargue la página.' : '';
  b.classList.toggle('hidden', !on);
}

// Se redefine en tienda.js
let onSesionInvalida = () => Session.clear();
