/* ===== Bike Store – formatos y reglas que se repiten en varias pantallas ===== */
export const money = (n) => '$' + String(Math.round(Number(n) || 0)).replace(/\B(?=(\d{3})+(?!\d))/g, '.');
export const fecha = (s) => (s ? String(s).replace('T', ' ').slice(0, 16) : '');
export const numFactura = (n) => 'FAC-' + String(n).padStart(6, '0');
export const LOW = 5; // umbral visual de "quedan pocas" (igual a STOCK_BAJO_UMBRAL del backend)
export const SIN_MOVIMIENTO = typeof window !== 'undefined' && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
export const stockTxt = (n) => (n <= 0 ? 'Sin unidades disponibles' : n + (n === 1 ? ' unidad disponible' : ' unidades disponibles'));
export const MSG_ADMIN_COMPRA = 'La cuenta de administrador no realiza compras. Inicie sesión con una cuenta de cliente';

// Contraseña: 8 a 64 caracteres con mayúscula, minúscula, número y especial (máx. 72 bytes por bcrypt)
export const pwOk = (p) => /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9]).{8,64}$/.test(p) && new TextEncoder().encode(p).length <= 72;
export const pwLargo = (p) => p.length > 64 || new TextEncoder().encode(p).length > 72;
export const PW_HELP = 'Entre 8 y 64 caracteres, con mayúscula, minúscula, número y carácter especial.';
export const PW_ERR = 'La contraseña debe tener entre 8 y 64 caracteres, con mayúscula, minúscula, número y carácter especial';
// Correo: igual que el backend (usuario con letras, números y . _ % + -; dominio que termina en .letras)
export const EMAIL_RE = /^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]+$/;

// Caracteres permitidos en los textos, igual que el backend (sin emojis, sin < > ni caracteres invisibles)
const L = 'A-Za-zÁÉÍÓÚÜÑáéíóúüñ';
const TEXTO = {
  nombreProducto: [new RegExp(`^[${L}0-9 .,/()+'&°#-]+$`), "El nombre del producto solo puede tener letras, números, espacios y los signos . , - / ( ) + ' & ° #"],
  descripcion: [new RegExp(`^[${L}0-9 \r\n.,;:/()+°%¿?¡!"'&#-]+$`), 'La descripción solo puede tener letras, números, espacios y signos de puntuación comunes'],
  categoria: [new RegExp(`^[${L} ]+$`), 'El nombre de la categoría solo puede tener letras y espacios'],
  direccion: [new RegExp(`^[${L}0-9 .,#/°º-]+$`), 'La dirección solo puede tener letras, números, espacios y los signos # - . , / °']
};
// Devuelve el mensaje de error, o null si el texto está bien
export const errorTexto = (v, tipo) => (TEXTO[tipo][0].test(String(v || '').trim()) ? null : TEXTO[tipo][1]);

/* Mismas reglas que el backend (como en las tarjetas reales): número de 12 a 19 dígitos,
   American Express (34/37) de 15 con código de 4; las demás con código de 3; MM/AA con mes 01–12 y sin vencer. */
export function errorTarjeta(numero, venc, codigo, titular = '') {
  const n = String(numero).replace(/\D/g, ''), amex = /^3[47]/.test(n);
  if (n.length < 12 || n.length > 19) return ['p-numero_tarjeta', 'El número de tarjeta debe tener entre 12 y 19 dígitos'];
  if (amex && n.length !== 15) return ['p-numero_tarjeta', 'Las tarjetas American Express tienen 15 dígitos'];
  if (!/^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ ]{3,100}$/.test(String(titular).trim())) return ['p-nombre_titular', 'El nombre del titular debe tener solo letras (de 3 a 100 caracteres)'];
  const f = String(venc).trim().match(/^(0[1-9]|1[0-2])\/(\d{2})$/);
  if (!f) return ['p-fecha_vencimiento', 'La fecha de vencimiento debe tener el formato MM/AA'];
  const hoy = new Date(), anio = 2000 + Number(f[2]), mes = Number(f[1]);
  if (anio < hoy.getFullYear() || (anio === hoy.getFullYear() && mes < hoy.getMonth() + 1)) return ['p-fecha_vencimiento', 'La tarjeta está vencida'];
  const c = String(codigo).trim();
  if (amex && !/^\d{4}$/.test(c)) return ['p-codigo_seguridad', 'El código de seguridad de American Express tiene 4 dígitos (al frente de la tarjeta)'];
  if (!amex && !/^\d{3}$/.test(c)) return ['p-codigo_seguridad', 'El código de seguridad debe tener 3 dígitos (al respaldo de la tarjeta)'];
  return null;
}

export function descargarBlob({ blob, nombre }) {
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = nombre;
  document.body.appendChild(a); a.click(); a.remove();
  setTimeout(() => URL.revokeObjectURL(a.href), 5000);
}
