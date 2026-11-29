const multer = require('multer');
const AppError = require('../utils/AppError');

function notFound(req, res) {
  res.status(404).json({ ok: false, message: 'Ruta no encontrada' });
}

function errorHandler(error, req, res, next) {
  if (error instanceof AppError) return res.status(error.status).json({ ok: false, message: error.message });
  if (error instanceof multer.MulterError) {
    const msg = error.code === 'LIMIT_FILE_SIZE'
      ? 'La imagen supera el tamaño máximo permitido'
      : `Error al subir el archivo: ${error.message} (el campo debe llamarse imagen_producto)`;
    return res.status(400).json({ ok: false, message: msg });
  }
  if (error.type === 'entity.parse.failed') {
    return res.status(400).json({ ok: false, message: 'El cuerpo de la petición no es un JSON válido' });
  }
  if (error.code === 'ER_DUP_ENTRY') return res.status(409).json({ ok: false, message: 'El registro ya existe' });
  if (error.code === 'ER_ROW_IS_REFERENCED_2') {
    return res.status(409).json({ ok: false, message: 'No se puede eliminar: el registro está referenciado' });
  }
  console.error(error);
  res.status(500).json({ ok: false, message: 'Error interno del servidor' });
}

module.exports = { notFound, errorHandler };
