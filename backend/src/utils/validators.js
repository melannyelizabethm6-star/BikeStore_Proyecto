const AppError = require('./AppError');

const MSG_INCOMPLETO = 'Debe completar todos los campos obligatorios';

const esVacio = (v) => v === undefined || v === null || String(v).trim() === '';
// Correo: usuario con letras, números y . _ % + -; dominio con letras, números y guiones; termina en .letras
const esCorreo = (v) => /^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]+$/.test(String(v || '').trim());

// Caracteres permitidos en los textos (sin emojis, sin < > y sin caracteres invisibles o de control)
const L = 'A-Za-zÁÉÍÓÚÜÑáéíóúüñ';
const TEXTO = {
  // (el guion va al final de cada lista para que no se lea como un rango)
  nombreProducto: { re: new RegExp(`^[${L}0-9 .,/()+'&°#-]+$`), msg: "El nombre del producto solo puede tener letras, números, espacios y los signos . , - / ( ) + ' & ° #" },
  descripcion: { re: new RegExp(`^[${L}0-9 \\r\\n.,;:/()+°%¿?¡!"'&#-]+$`), msg: 'La descripción solo puede tener letras, números, espacios y signos de puntuación comunes' },
  categoria: { re: new RegExp(`^[${L} ]+$`), msg: 'El nombre de la categoría solo puede tener letras y espacios' },
  direccion: { re: new RegExp(`^[${L}0-9 .,#/°º-]+$`), msg: 'La dirección solo puede tener letras, números, espacios y los signos # - . , / °' }
};
function validarTexto(v, tipo) {
  if (!TEXTO[tipo].re.test(String(v).trim())) throw new AppError(TEXTO[tipo].msg, 400);
}
// 8 a 64 caracteres (y máx. 72 bytes, el límite real de bcrypt) con mayúscula, minúscula, número y especial
const PW_MAX = 64;
const passwordSegura = (v) =>
  /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9]).{8,64}$/.test(String(v || '')) && Buffer.byteLength(String(v)) <= 72;
const normalizarRespuesta = (v) => String(v || '').trim().toLowerCase();

function validarPasswordNueva(pw) {
  if (String(pw || '').length > PW_MAX || Buffer.byteLength(String(pw || '')) > 72) {
    throw new AppError('La contraseña puede tener máximo 64 caracteres', 400);
  }
  if (!passwordSegura(pw)) {
    throw new AppError(
      'La contraseña debe tener entre 8 y 64 caracteres, con mayúscula, minúscula, número y carácter especial',
      400
    );
  }
}

function enteroPositivo(v, nombre = 'El valor') {
  // Solo números o texto con dígitos: true, [1] u objetos no se convierten en 1
  const n = typeof v === 'number' || (typeof v === 'string' && /^\s*\d+\s*$/.test(v)) ? Number(v) : NaN;
  if (!Number.isInteger(n) || n <= 0) throw new AppError(`${nombre} debe ser un número entero mayor que cero`, 400);
  return n;
}

// AAAA-MM-DD y que la fecha exista en el calendario (2026-02-30 o 2026-13-01 no existen)
const fechaReal = (v) => {
  if (typeof v !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(v)) return false;
  const d = new Date(v + 'T00:00:00Z');
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === v;
};

function validarFechas(inicio, fin) {
  if (inicio && !fechaReal(inicio)) throw new AppError('Fecha inicial inválida (use AAAA-MM-DD con una fecha que exista)', 400);
  if (fin && !fechaReal(fin)) throw new AppError('Fecha final inválida (use AAAA-MM-DD con una fecha que exista)', 400);
  if (inicio && fin && inicio > fin) {
    throw new AppError('La fecha inicial no puede ser mayor que la fecha final', 400);
  }
}

module.exports = {
  MSG_INCOMPLETO, esVacio, esCorreo, validarTexto, passwordSegura, normalizarRespuesta,
  validarPasswordNueva, enteroPositivo, validarFechas
};
