const { query } = require('../config/db');
const AppError = require('../utils/AppError');
const { MSG_INCOMPLETO, esVacio, validarTexto } = require('../utils/validators');

const { precioMinimo } = require('../utils/precioMinimo');

// Cada categoría lleva su precio mínimo para que el formulario de productos lo muestre
const listar = async () => (await query('SELECT * FROM categoria ORDER BY nombre_categoria'))
  .map((c) => ({ ...c, precio_minimo: precioMinimo(c.id_categoria) }));

async function obtener(id) {
  const [c] = await query('SELECT * FROM categoria WHERE id_categoria = ?', [id]);
  if (!c) throw new AppError('La categoría no existe', 404);
  return c;
}

// Las categorías son fijas (Bicicletas, Cascos, Accesorios, Repuestos): el administrador no crea nuevas
async function crear() {
  throw new AppError('No está permitido crear categorías. Las categorías de la tienda son fijas', 403);
}

async function actualizar(id, { nombre_categoria }) {
  await obtener(id);
  if (esVacio(nombre_categoria)) throw new AppError(MSG_INCOMPLETO, 400);
  // Debe ser texto: un objeto renombraría la categoría a "[object Object]"
  if (typeof nombre_categoria !== 'string') throw new AppError('El nombre de la categoría debe ser texto', 400);
  const nombre = nombre_categoria.trim();
  validarTexto(nombre, 'categoria');
  if (nombre.length > 60) throw new AppError('El nombre de la categoría admite máximo 60 caracteres', 400);
  const [dup] = await query('SELECT id_categoria FROM categoria WHERE nombre_categoria = ? AND id_categoria <> ?', [nombre, id]);
  if (dup) throw new AppError('Ya existe una categoría con ese nombre', 409);
  await query('UPDATE categoria SET nombre_categoria = ? WHERE id_categoria = ?', [nombre, id]);
  return obtener(id);
}

async function inactivar(id) {
  const c = await obtener(id);
  if (c.estado_categoria === 'Inactivo') throw new AppError('La categoría ya está inactiva', 409);
  const [{ total }] = await query(
    "SELECT COUNT(*) AS total FROM producto WHERE id_categoria = ? AND estado_producto = 'Activo'", [id]);
  if (total > 0) throw new AppError('No se puede inactivar una categoría que tiene productos activos', 409);
  await query("UPDATE categoria SET estado_categoria = 'Inactivo' WHERE id_categoria = ?", [id]);
  return obtener(id);
}

async function activar(id) {
  const c = await obtener(id);
  if (c.estado_categoria === 'Activo') throw new AppError('La categoría ya está activa', 409);
  await query("UPDATE categoria SET estado_categoria = 'Activo' WHERE id_categoria = ?", [id]);
  return obtener(id);
}

module.exports = { listar, obtener, crear, actualizar, inactivar, activar };
