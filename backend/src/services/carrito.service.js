const { query, withTransaction } = require('../config/db');
const AppError = require('../utils/AppError');
const { enteroPositivo } = require('../utils/validators');
const { disponibilidad, imagenUrl, redondear } = require('../utils/format');

// Carrito activo = el del usuario que todavía no originó un pedido
async function carritoActivo(idUsuario, conn = null) {
  const run = conn ? (s, p) => conn.query(s, p).then((r) => r[0]) : query;
  const [c] = await run(
    `SELECT c.* FROM carrito c LEFT JOIN pedido p ON p.id_carrito = c.id_carrito
      WHERE c.id_usuario = ? AND p.numero_pedido IS NULL ORDER BY c.id_carrito DESC LIMIT 1`, [idUsuario]);
  return c || null;
}

// Bloquea el carrito dentro de la transacción y confirma que sigue activo (sin pedido).
// Así un pago y un cambio al mismo tiempo no dejan un pedido pagado con otras cantidades (RN-08).
async function bloquearActivo(conn, idCarrito) {
  await conn.query('SELECT id_carrito FROM carrito WHERE id_carrito = ? FOR UPDATE', [idCarrito]);
  const [[ped]] = await conn.query('SELECT numero_pedido FROM pedido WHERE id_carrito = ?', [idCarrito]);
  if (ped) throw new AppError('Este carrito ya fue pagado y no se puede modificar. Actualice la página', 409);
}

async function recalcular(conn, idCarrito) {
  await conn.query(
    `UPDATE carrito SET total_carrito = COALESCE((SELECT SUM(cantidad * precio_unitario) FROM contiene WHERE id_carrito = ?), 0)
      WHERE id_carrito = ?`, [idCarrito, idCarrito]);
}

async function ver(idUsuario) {
  const c = await carritoActivo(idUsuario);
  if (!c) return { id_carrito: null, items: [], total_carrito: 0, mensaje: 'Su carrito está vacío' };
  const items = await query(
    `SELECT ct.id_producto, p.nombre_producto, p.imagen_producto, p.cantidad_stock, p.estado_producto,
            ct.cantidad, ct.precio_unitario
       FROM contiene ct JOIN producto p ON p.id_producto = ct.id_producto
      WHERE ct.id_carrito = ? ORDER BY p.nombre_producto`, [c.id_carrito]);
  const lista = items.map((i) => ({
    id_producto: i.id_producto,
    nombre_producto: i.nombre_producto,
    imagen_url: imagenUrl(i.imagen_producto),
    cantidad: i.cantidad,
    precio_unitario: i.precio_unitario,
    subtotal: redondear(i.cantidad * i.precio_unitario), // derivado, no se almacena
    stock_disponible: i.cantidad_stock,
    disponibilidad: disponibilidad(i.cantidad_stock),
    estado_producto: i.estado_producto
  }));
  return {
    id_carrito: c.id_carrito, items: lista, total_carrito: c.total_carrito,
    mensaje: lista.length ? undefined : 'Su carrito está vacío'
  };
}

async function validarProducto(idProducto) {
  const [p] = await query(
    `SELECT p.*, c.estado_categoria FROM producto p JOIN categoria c ON c.id_categoria = p.id_categoria
      WHERE p.id_producto = ?`, [idProducto]);
  if (!p || p.estado_producto !== 'Activo' || p.estado_categoria !== 'Activo') {
    throw new AppError('El producto no existe o no está disponible', 404);
  }
  return p;
}

async function agregar(idUsuario, { id_producto, cantidad = 1 }) {
  const idP = enteroPositivo(id_producto, 'El id_producto');
  const cant = enteroPositivo(cantidad, 'La cantidad');
  const p = await validarProducto(idP);
  if (p.cantidad_stock === 0) throw new AppError('El producto está agotado', 409);

  await withTransaction(async (conn) => {
    let c = await carritoActivo(idUsuario, conn);
    if (!c) {
      const [r] = await conn.query('INSERT INTO carrito (id_usuario) VALUES (?)', [idUsuario]);
      c = { id_carrito: r.insertId };
    } else await bloquearActivo(conn, c.id_carrito);
    const [[linea]] = await conn.query('SELECT cantidad FROM contiene WHERE id_carrito = ? AND id_producto = ?', [c.id_carrito, idP]);
    const nueva = (linea ? linea.cantidad : 0) + cant;
    if (nueva > p.cantidad_stock) {
      throw new AppError(`La cantidad solicitada supera las existencias (disponibles: ${p.cantidad_stock})`, 409);
    }
    if (linea) {
      await conn.query('UPDATE contiene SET cantidad = ? WHERE id_carrito = ? AND id_producto = ?', [nueva, c.id_carrito, idP]);
    } else {
      await conn.query('INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) VALUES (?, ?, ?, ?)',
        [c.id_carrito, idP, cant, p.precio_producto]);
    }
    await recalcular(conn, c.id_carrito);
  });
  return ver(idUsuario);
}

async function modificar(idUsuario, idProducto, { cantidad }) {
  const idP = enteroPositivo(idProducto, 'El id_producto');
  const cant = enteroPositivo(cantidad, 'La cantidad');
  const c = await carritoActivo(idUsuario);
  if (!c) throw new AppError('Su carrito está vacío', 404);
  const [linea] = await query('SELECT * FROM contiene WHERE id_carrito = ? AND id_producto = ?', [c.id_carrito, idP]);
  if (!linea) throw new AppError('El producto no está en su carrito', 404);
  const [p] = await query(
    `SELECT p.nombre_producto, p.cantidad_stock, p.estado_producto, c.estado_categoria
       FROM producto p JOIN categoria c ON c.id_categoria = p.id_categoria WHERE p.id_producto = ?`, [idP]);
  // Un producto inactivo (o de una categoría inactiva) ya no se puede comprar: solo se puede retirar del carrito
  if (p.estado_producto !== 'Activo' || p.estado_categoria !== 'Activo') {
    throw new AppError(`El producto "${p.nombre_producto}" ya no está disponible. Retírelo del carrito`, 409);
  }
  if (cant > p.cantidad_stock) {
    throw new AppError(`La cantidad solicitada supera las existencias (disponibles: ${p.cantidad_stock}). Se conserva la cantidad anterior (${linea.cantidad})`, 409);
  }
  await withTransaction(async (conn) => {
    await bloquearActivo(conn, c.id_carrito);
    await conn.query('UPDATE contiene SET cantidad = ? WHERE id_carrito = ? AND id_producto = ?', [cant, c.id_carrito, idP]);
    await recalcular(conn, c.id_carrito);
  });
  return ver(idUsuario);
}

async function eliminar(idUsuario, idProducto) {
  const idP = enteroPositivo(idProducto, 'El id_producto');
  const c = await carritoActivo(idUsuario);
  if (!c) throw new AppError('Su carrito está vacío', 404);
  const [linea] = await query('SELECT 1 FROM contiene WHERE id_carrito = ? AND id_producto = ?', [c.id_carrito, idP]);
  if (!linea) throw new AppError('El producto no está en su carrito', 404);
  await withTransaction(async (conn) => {
    await bloquearActivo(conn, c.id_carrito);
    await conn.query('DELETE FROM contiene WHERE id_carrito = ? AND id_producto = ?', [c.id_carrito, idP]);
    await recalcular(conn, c.id_carrito);
  });
  return ver(idUsuario);
}

module.exports = { carritoActivo, bloquearActivo, ver, agregar, modificar, eliminar };
