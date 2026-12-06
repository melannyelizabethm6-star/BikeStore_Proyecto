const { query } = require('../config/db');
const AppError = require('../utils/AppError');
const { productoPublico } = require('../utils/format');

const categoriasActivas = () =>
  query("SELECT id_categoria, nombre_categoria FROM categoria WHERE estado_categoria = 'Activo' ORDER BY nombre_categoria");

async function listar({ categoria, buscar, orden }) {
  const where = ["p.estado_producto = 'Activo'", "c.estado_categoria = 'Activo'"];
  const params = [];
  if (categoria) {
    if (!Number.isInteger(Number(categoria))) throw new AppError('La categoría debe ser un número (id_categoria)', 400);
    where.push('p.id_categoria = ?'); params.push(Number(categoria));
  }
  const texto = String(buscar ?? '').trim();
  if (texto) { where.push("p.nombre_producto LIKE ? ESCAPE '\\\\'"); params.push(`%${texto.replace(/[\\%_]/g, '\\$&')}%`); } // % y _ se buscan como texto
  let order = 'p.nombre_producto ASC';
  if (orden === 'precio_asc') order = 'p.precio_producto ASC, p.nombre_producto ASC';
  else if (orden === 'precio_desc') order = 'p.precio_producto DESC, p.nombre_producto ASC';
  else if (orden) throw new AppError("Orden inválido (use 'precio_asc' o 'precio_desc')", 400);

  const rows = await query(
    `SELECT p.*, c.nombre_categoria FROM producto p JOIN categoria c ON c.id_categoria = p.id_categoria
      WHERE ${where.join(' AND ')} ORDER BY ${order}`, params);
  return rows.map(productoPublico);
}

async function detalle(id) {
  // Un id que no es entero positivo (por ejemplo /catalogo/abc) no existe
  if (!Number.isInteger(id) || id <= 0) throw new AppError('El producto no existe o no está disponible en el catálogo', 404);
  const [p] = await query(
    `SELECT p.*, c.nombre_categoria FROM producto p JOIN categoria c ON c.id_categoria = p.id_categoria
      WHERE p.id_producto = ? AND p.estado_producto = 'Activo' AND c.estado_categoria = 'Activo'`, [id]);
  if (!p) throw new AppError('El producto no existe o no está disponible en el catálogo', 404);
  return productoPublico(p);
}

module.exports = { listar, detalle, categoriasActivas };
