const AppError = require('./AppError');

const MSG_INCOMPLETO = 'Debe completar todos los campos obligatorios';

const esVacio = (v) => v === undefined || v === null || String(v).trim() === '';
const esCorreo = (v) => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(String(v || '').trim());
const passwordSegura = (v) =>
  /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9]).{8,}$/.test(String(v || ''));
const normalizarRespuesta = (v) => String(v || '').trim().toLowerCase();

function validarPasswordNueva(pw) {
  if (!passwordSegura(pw)) {
    throw new AppError(
      'La contraseña debe tener mínimo 8 caracteres, con mayúscula, minúscula, número y carácter especial',
      400
    );
  }
}

function enteroPositivo(v, nombre = 'El valor') {
  const n = Number(v);
  if (!Number.isInteger(n) || n <= 0) throw new AppError(`${nombre} debe ser un número entero mayor que cero`, 400);
  return n;
}

function validarFechas(inicio, fin) {
  const re = /^\d{4}-\d{2}-\d{2}$/;
  if (inicio && !re.test(inicio)) throw new AppError('Fecha inicial inválida (use AAAA-MM-DD)', 400);
  if (fin && !re.test(fin)) throw new AppError('Fecha final inválida (use AAAA-MM-DD)', 400);
  if (inicio && fin && inicio > fin) {
    throw new AppError('La fecha inicial no puede ser mayor que la fecha final', 400);
  }
}

module.exports = {
  MSG_INCOMPLETO, esVacio, esCorreo, passwordSegura, normalizarRespuesta,
  validarPasswordNueva, enteroPositivo, validarFechas
};
