/* ===== Bike Store – cliente de la API REST (backend Express en /api) =====
   La página la sirve el mismo backend (http://localhost:3000 o http://IP-del-PC:3000),
   así que se usan rutas relativas. En desarrollo (npm run dev) Vite reenvía /api y /uploads al puerto 3000. */
const API_BASE = '/api';

// Las imágenes de ejemplo del backend se muestran con las del diseño (carpeta public/img/productos).
// Los repuestos tienen su propia imagen de ejemplo; catDe guarda la categoría de cada producto.
export const catDe = {};
export const assetUrl = (u, cat) => {
  if (!u) return '';
  if (/^https?:\/\//.test(u)) return u;
  const m = /uploads\/productos\/ejemplo-(\w+)\.png$/.exec(u);
  if (m) return `/img/productos/ejemplo-${String(cat || '').toLowerCase() === 'repuestos' ? 'repuesto' : m[1]}.png`;
  return u;
};

export const Session = {
  KEY: 'bs_session',
  get() { try { return JSON.parse(localStorage.getItem(this.KEY)) || null; } catch (e) { return null; } },
  set(s) { try { localStorage.setItem(this.KEY, JSON.stringify(s)); } catch (e) { /* sin almacenamiento */ } },
  clear() { try { localStorage.removeItem(this.KEY); } catch (e) { /* sin almacenamiento */ } },
  token() { const s = this.get(); return s && s.token; },
  user() { const s = this.get(); return s && s.usuario; }
};

export class ApiError extends Error {
  constructor(message, status) { super(message); this.status = status; }
}

// Avisos que escucha la aplicación: sin conexión y sesión vencida
const oyentes = { offline: () => {}, sesionInvalida: () => Session.clear() };
export const alAvisar = (evento, fn) => { oyentes[evento] = fn; };

/**
 * Llama a la API. body: objeto (se envía JSON) o FormData (multipart).
 * Devuelve el JSON de respuesta, o { blob, nombre } si raw=true y la respuesta no es JSON.
 */
export async function api(path, { method = 'GET', body, auth = true, raw = false } = {}) {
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
    oyentes.offline(true);
    throw new ApiError('No fue posible conectar con el servidor. Verifique que el backend esté encendido.', 0);
  }
  oyentes.offline(false);

  const tipo = res.headers.get('Content-Type') || '';
  if (raw && res.ok && !tipo.includes('application/json')) {
    return { blob: await res.blob(), nombre: nombreArchivo(res) };
  }
  let data = null;
  try { data = await res.json(); } catch (e) { data = null; }
  if (!res.ok || (data && data.ok === false)) {
    const msg = (data && data.message) || 'Ocurrió un error inesperado. Intente nuevamente';
    // Sesión vencida o cuenta inactiva: se cierra la sesión local
    if (auth && t && (res.status === 401 || (res.status === 403 && /inactiva/i.test(msg)))) oyentes.sesionInvalida(msg);
    throw new ApiError(msg, res.status);
  }
  return data;
}

function nombreArchivo(res) {
  const cd = res.headers.get('Content-Disposition') || '';
  const m = cd.match(/filename="?([^";]+)"?/i);
  return m ? m[1] : 'archivo';
}
