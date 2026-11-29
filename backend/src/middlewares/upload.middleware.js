const fs = require('fs');
const path = require('path');
const multer = require('multer');
const AppError = require('../utils/AppError');
const env = require('../config/env');

const UPLOAD_DIR = path.join(__dirname, '..', '..', 'uploads', 'productos');
fs.mkdirSync(UPLOAD_DIR, { recursive: true });
const ALLOWED_MIME = ['image/jpeg', 'image/png'];

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, UPLOAD_DIR),
  filename: (req, file, cb) => {
    const ext = file.mimetype === 'image/png' ? '.png' : '.jpg';
    cb(null, `${Date.now()}-${Math.round(Math.random() * 1e9)}${ext}`);
  }
});

const fileFilter = (req, file, cb) => {
  if (!ALLOWED_MIME.includes(file.mimetype)) {
    return cb(new AppError('Formato de imagen no permitido (solo JPG o PNG)', 400));
  }
  cb(null, true);
};

// Campo multipart: imagen_producto
const subirImagenProducto = multer({
  storage, fileFilter, limits: { fileSize: env.maxImageMb * 1024 * 1024 }
}).single('imagen_producto');

// Borra una imagen subida. Nunca las de ejemplo ni las de los datos de prueba (seed-*),
// porque varias filas de producto comparten esos archivos. Devuelve una promesa.
async function borrarImagen(ruta) {
  if (!ruta || /^https?:\/\//.test(ruta)) return;
  const nombre = path.basename(ruta);
  if (nombre.startsWith('ejemplo-') || nombre.startsWith('seed-')) return;
  const archivo = path.join(UPLOAD_DIR, nombre);
  if (archivo.startsWith(UPLOAD_DIR)) await fs.promises.unlink(archivo).catch(() => {});
}

module.exports = { subirImagenProducto, borrarImagen, UPLOAD_DIR };
