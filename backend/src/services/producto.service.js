const { query } = require('../config/db');
const AppError = require('../utils/AppError');
const { MSG_INCOMPLETO, esVacio, validarTexto } = require('../utils/validators');
const { productoPublico } = require('../utils/format');
const { precioMinimo, pesos } = require('../utils/precioMinimo');

const STOCK_MAX = 9999; // tope de existencias por producto
const PRECIO_MAX = 99999999.99; // tope de precio_producto DECIMAL(10,2)

const BASE = `SELECT p.*, c.nombre_categoria, c.estado_categoria
                FROM producto p JOIN categoria c ON c.id_categoria = p.id_categoria`;

async function listar({ estado, categoria, buscar }) {
  const where = []; const params = [];
  if (estado) {
    if (!['Activo', 'Inactivo'].includes(estado)) throw new AppError("Estado inválido (use 'Activo' o 'Inactivo')", 400);
    where.push('p.estado_producto = ?'); params.push(estado);
  }
  if (categoria) {
    if (!/^\d+$/.test(String(categoria))) throw new AppError('La categoría debe ser un número (id_categoria)', 400);
    where.push('p.id_categoria = ?'); params.push(Number(categoria));
  }
  if (buscar) { where.push('p.nombre_producto LIKE ?'); params.push(`%${String(buscar).trim()}%`); }
  const rows = await query(`${BASE} ${where.length ? 'WHERE ' + where.join(' AND ') : ''} ORDER BY p.id_producto`, params);
  return rows.map(productoPublico);
}

async function obtener(id) {
  const [p] = await query(`${BASE} WHERE p.id_producto = ?`, [id]);
  if (!p) throw new AppError('El producto no existe', 404);
  return p;
}

function validarCampos({ nombre_producto, descripcion_producto, precio_producto, cantidad_stock, id_categoria }, parcial = false) {
  const req = { nombre_producto, descripcion_producto, precio_producto, cantidad_stock, id_categoria };
  if (!parcial && Object.values(req).some(esVacio)) throw new AppError(MSG_INCOMPLETO, 400);
  // Nombre y descripción deben ser texto; precio, cantidad y categoría, números (true u objetos no sirven)
  if ([nombre_producto, descripcion_producto].some((v) => v !== undefined && typeof v !== 'string')) {
    throw new AppError('El nombre y la descripción deben ser texto', 400);
  }
  if ([precio_producto, cantidad_stock, id_categoria].some((v) => v !== undefined && typeof v !== 'number' && typeof v !== 'string')) {
    throw new AppError('El precio, la cantidad y la categoría deben ser números', 400);
  }
  // Al actualizar, un campo que se manda vacío no se ignora ni se vuelve 0: se pide completarlo
  if (parcial && [nombre_producto, descripcion_producto, precio_producto, cantidad_stock, id_categoria].some((v) => v !== undefined && esVacio(v))) {
    throw new AppError(MSG_INCOMPLETO, 400);
  }
  if (id_categoria !== undefined && !/^\s*\d+\s*$/.test(String(id_categoria))) throw new AppError('La categoría seleccionada no existe', 400);
  if (nombre_producto !== undefined) {
    if (esVacio(nombre_producto)) throw new AppError(MSG_INCOMPLETO, 400);
    if (String(nombre_producto).trim().length > 100) throw new AppError('El nombre admite máximo 100 caracteres', 400);
    validarTexto(nombre_producto, 'nombreProducto');
  }
  if (descripcion_producto !== undefined) {
    if (esVacio(descripcion_producto)) throw new AppError(MSG_INCOMPLETO, 400);
    if (String(descripcion_producto).trim().length > 500) throw new AppError('La descripción admite máximo 500 caracteres', 400);
    validarTexto(descripcion_producto, 'descripcion');
  }
  if (precio_producto !== undefined) {
    // Solo cifras con punto decimal opcional: 0x10, 1e3 o Infinity no son precios
    if (typeof precio_producto === 'string' && !/^\s*-?\d+(\.\d+)?\s*$/.test(precio_producto)) throw new AppError('El precio debe ser un número (por ejemplo 150000 o 150000.50)', 400);
    const p = Number(precio_producto);
    if (!(p > 0)) throw new AppError('El precio debe ser mayor que cero', 400);
    if (p > PRECIO_MAX) throw new AppError('El precio máximo permitido es $99.999.999,99', 400);
    if (Math.abs(p * 100 - Math.round(p * 100)) > 1e-6) throw new AppError('El precio admite máximo 2 decimales', 400);
  }
  if (cantidad_stock !== undefined) {
    // Solo cifras: 0x10 o 1e3 no son cantidades
    const n = typeof cantidad_stock === 'string' && !/^\s*-?\d+\s*$/.test(cantidad_stock) ? NaN : Number(cantidad_stock);
    if (!Number.isInteger(n) || n < 0) throw new AppError('La cantidad no puede ser negativa y debe ser un número entero', 400);
    if (n > STOCK_MAX) throw new AppError('La cantidad máxima permitida es 9.999 unidades', 400);
  }
}

// El precio debe alcanzar el mínimo de su categoría (ver utils/precioMinimo.js)
async function validarPrecioMinimo(precio, id_categoria) {
  const min = precioMinimo(id_categoria);
  if (Number(precio) >= min) return;
  const [c] = await query('SELECT nombre_categoria FROM categoria WHERE id_categoria = ?', [id_categoria]);
  throw new AppError(`El precio mínimo para ${c ? c.nombre_categoria : 'esta categoría'} es ${pesos(min)}`, 400);
}

async function validarCategoriaActiva(id_categoria) {
  const [c] = await query('SELECT estado_categoria FROM categoria WHERE id_categoria = ?', [id_categoria]);
  if (!c) throw new AppError('La categoría seleccionada no existe', 400);
  if (c.estado_categoria !== 'Activo') throw new AppError('La categoría seleccionada está inactiva', 400);
}

// Imagen por enlace (https) o por archivo subido (JPG/PNG). Devuelve lo que se guarda en imagen_producto.
const IMG_URL_MAX = 255; // VARCHAR(255) en la BD
function imagenDe(body, archivo) {
  const enlace = body.imagen_enlace !== undefined ? String(body.imagen_enlace).trim() : '';
  if (archivo && enlace) throw new AppError('Use solo una opción para la imagen: el enlace o el archivo', 400);
  if (archivo) return `uploads/productos/${archivo.filename}`;
  if (!enlace) return null;
  if (enlace.length > IMG_URL_MAX) throw new AppError('El enlace de la imagen no puede superar 255 caracteres', 400);
  let u;
  try { u = new URL(enlace); } catch { throw new AppError('El enlace de la imagen no es válido', 400); }
  if (u.protocol !== 'https:') throw new AppError('El enlace de la imagen debe empezar por https://', 400);
  if (u.href.length > IMG_URL_MAX) throw new AppError('El enlace de la imagen no puede superar 255 caracteres', 400);
  return u.href;
}

async function crear(body, archivo) {
  validarCampos(body);
  const imagen = imagenDe(body, archivo);
  if (!imagen) throw new AppError('Debe adjuntar la imagen del producto (archivo JPG o PNG) o pegar su enlace https', 400);
  await validarCategoriaActiva(body.id_categoria);
  await validarPrecioMinimo(body.precio_producto, body.id_categoria);
  const nombre = String(body.nombre_producto).trim();
  const [dup] = await query('SELECT id_producto FROM producto WHERE nombre_producto = ?', [nombre]);
  if (dup) throw new AppError('Ya existe un producto con ese nombre', 409);
  const r = await query(
    `INSERT INTO producto (id_categoria, nombre_producto, descripcion_producto, precio_producto, cantidad_stock, imagen_producto)
     VALUES (?, ?, ?, ?, ?, ?)`,
    [Number(body.id_categoria), nombre, String(body.descripcion_producto).trim(), Number(body.precio_producto),
      Number(body.cantidad_stock), imagen]);
  return productoPublico(await obtener(r.insertId));
}

// Devuelve { producto, imagenAnterior } para que el controlador borre el archivo viejo
async function actualizar(id, body, archivo) {
  const actual = await obtener(id);
  validarCampos(body, true);
  const imagen = imagenDe(body, archivo);
  if (body.id_categoria !== undefined && Number(body.id_categoria) !== actual.id_categoria) {
    await validarCategoriaActiva(body.id_categoria);
  }
  if (body.precio_producto !== undefined || body.id_categoria !== undefined) {
    await validarPrecioMinimo(body.precio_producto ?? actual.precio_producto,
      body.id_categoria !== undefined ? body.id_categoria : actual.id_categoria);
  }
  if (body.nombre_producto !== undefined) {
    const [dup] = await query('SELECT id_producto FROM producto WHERE nombre_producto = ? AND id_producto <> ?',
      [String(body.nombre_producto).trim(), id]);
    if (dup) throw new AppError('Ya existe un producto con ese nombre', 409);
  }
  const campos = []; const vals = [];
  const set = (col, v) => { campos.push(`${col} = ?`); vals.push(v); };
  if (body.nombre_producto !== undefined) set('nombre_producto', String(body.nombre_producto).trim());
  if (body.descripcion_producto !== undefined) set('descripcion_producto', String(body.descripcion_producto).trim());
  if (body.precio_producto !== undefined) set('precio_producto', Number(body.precio_producto));
  if (body.cantidad_stock !== undefined) set('cantidad_stock', Number(body.cantidad_stock));
  if (body.id_categoria !== undefined) set('id_categoria', Number(body.id_categoria));
  if (imagen) set('imagen_producto', imagen);
  if (!campos.length) throw new AppError('No se enviaron datos para actualizar', 400);
  await query(`UPDATE producto SET ${campos.join(', ')} WHERE id_producto = ?`, [...vals, id]);
  return { producto: productoPublico(await obtener(id)), imagenAnterior: imagen && imagen !== actual.imagen_producto ? actual.imagen_producto : null };
}

async function inactivar(id) {
  const p = await obtener(id);
  if (p.estado_producto === 'Inactivo') throw new AppError('El producto ya está inactivo', 409);
  await query("UPDATE producto SET estado_producto = 'Inactivo' WHERE id_producto = ?", [id]);
  return productoPublico(await obtener(id));
}

async function activar(id) {
  const p = await obtener(id);
  if (p.estado_producto === 'Activo') throw new AppError('El producto ya está activo', 409);
  if (p.estado_categoria !== 'Activo') {
    throw new AppError('No se puede reactivar el producto porque su categoría está inactiva', 409);
  }
  await query("UPDATE producto SET estado_producto = 'Activo' WHERE id_producto = ?", [id]);
  return productoPublico(await obtener(id));
}

module.exports = { listar, obtener, crear, actualizar, inactivar, activar };
