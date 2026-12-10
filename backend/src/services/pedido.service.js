const PDFDocument = require('pdfkit');
const { query, withTransaction } = require('../config/db');
const AppError = require('../utils/AppError');
const { MSG_INCOMPLETO, esVacio, enteroPositivo, validarTexto } = require('../utils/validators');
const { redondear, numeroFactura } = require('../utils/format');
const carritoSvc = require('./carrito.service');

// Datos que exige cada método (simulación: NO se guardan en la BD)
const CAMPOS_METODO = {
  'Tarjeta de crédito o débito': ['numero_tarjeta', 'nombre_titular', 'fecha_vencimiento', 'codigo_seguridad'],
  Nequi: ['numero_celular']
};

const metodosActivos = async () => {
  const filas = await query("SELECT id_metodo_pago, nombre_metodo FROM metodo_pago WHERE estado_metodo = 'Activo' ORDER BY id_metodo_pago");
  return filas.map((m) => ({ ...m, campos_requeridos: CAMPOS_METODO[m.nombre_metodo] || [] }));
};

function validarDatosMetodo(nombre, d) {
  const campos = CAMPOS_METODO[nombre];
  if (!campos) throw new AppError(`El método de pago "${nombre}" no está soportado por el sistema`, 400);
  if (campos.some((c) => esVacio(d[c]))) throw new AppError(MSG_INCOMPLETO, 400);
  // Los datos del pago llegan como texto (o número): true, listas u objetos no sirven
  if (campos.some((c) => typeof d[c] !== 'string' && typeof d[c] !== 'number')) throw new AppError('Los datos del pago deben ser texto o números', 400);
  let numeroClave = '';
  if (nombre === 'Tarjeta de crédito o débito') {
    const num = String(d.numero_tarjeta).replace(/[\s-]/g, '');
    // Largo real de una tarjeta: máximo 19 dígitos (ISO/IEC 7812); el mínimo en uso es 12 (Maestro).
    // American Express (empieza por 34 o 37) siempre tiene 15 dígitos y su código es de 4.
    if (!/^\d{12,19}$/.test(num)) throw new AppError('El número de tarjeta debe tener entre 12 y 19 dígitos', 400);
    const esAmex = /^3[47]/.test(num);
    if (esAmex && num.length !== 15) throw new AppError('Las tarjetas American Express tienen 15 dígitos', 400);
    // Titular: nombre como aparece en la tarjeta (solo letras y espacios, de 3 a 100 caracteres)
    const titular = String(d.nombre_titular).trim();
    if (!/^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ ]{3,100}$/.test(titular)) throw new AppError('El nombre del titular debe tener solo letras (de 3 a 100 caracteres)', 400);
    const m = String(d.fecha_vencimiento).trim().match(/^(0[1-9]|1[0-2])\/(\d{2})$/);
    if (!m) throw new AppError('La fecha de vencimiento debe tener el formato MM/AA', 400);
    const ahora = new Date();
    const anio = 2000 + Number(m[2]); const mes = Number(m[1]);
    if (anio < ahora.getFullYear() || (anio === ahora.getFullYear() && mes < ahora.getMonth() + 1)) {
      throw new AppError('La tarjeta está vencida', 400);
    }
    const cvv = String(d.codigo_seguridad).trim();
    if (esAmex && !/^\d{4}$/.test(cvv)) throw new AppError('El código de seguridad de American Express tiene 4 dígitos (al frente de la tarjeta)', 400);
    if (!esAmex && !/^\d{3}$/.test(cvv)) throw new AppError('El código de seguridad debe tener 3 dígitos (al respaldo de la tarjeta)', 400);
    numeroClave = num;
  } else if (nombre === 'Nequi') {
    // Celular colombiano: 10 dígitos y empieza por 3
    if (!/^3\d{9}$/.test(String(d.numero_celular).trim())) throw new AppError('El número de celular debe tener 10 dígitos y empezar por 3', 400);
    numeroClave = String(d.numero_celular).trim();
  }
  return numeroClave;
}

async function lineasCarrito(idCarrito) {
  return query(
    `SELECT ct.id_producto, p.nombre_producto, ct.cantidad, ct.precio_unitario, p.cantidad_stock, p.estado_producto
       FROM contiene ct JOIN producto p ON p.id_producto = ct.id_producto
      WHERE ct.id_carrito = ? ORDER BY p.nombre_producto`, [idCarrito]);
}

// Cada producto del carrito debe seguir activo y con existencias suficientes
function validarLineas(lineas) {
  for (const l of lineas) {
    if (l.estado_producto !== 'Activo') throw new AppError(`El producto "${l.nombre_producto}" ya no está disponible. Retírelo del carrito`, 409);
    if (l.cantidad > l.cantidad_stock) {
      throw new AppError(`No hay existencias suficientes de "${l.nombre_producto}" (disponibles: ${l.cantidad_stock})`, 409);
    }
  }
}

async function resumen(idUsuario) {
  const c = await carritoSvc.carritoActivo(idUsuario);
  const lineas = c ? await lineasCarrito(c.id_carrito) : [];
  if (!lineas.length) throw new AppError('Su carrito está vacío. Agregue productos antes de pagar', 409);
  // Se avisa antes de llenar el pago (no al final) si algo del carrito ya no se puede comprar
  validarLineas(lineas);
  return {
    id_carrito: c.id_carrito,
    items: lineas.map((l) => ({ id_producto: l.id_producto, nombre_producto: l.nombre_producto, cantidad: l.cantidad,
      precio_unitario: l.precio_unitario, subtotal: redondear(l.cantidad * l.precio_unitario) })),
    total_a_pagar: c.total_carrito,
    metodos_pago: await metodosActivos()
  };
}

async function pagar(idUsuario, body) {
  const { id_metodo_pago, direccion_envio } = body;
  if (esVacio(id_metodo_pago) || esVacio(direccion_envio)) throw new AppError(MSG_INCOMPLETO, 400);
  // La dirección debe ser texto (un objeto se guardaría como "[object Object]")
  if (typeof direccion_envio !== 'string') throw new AppError('La dirección de envío debe ser un texto', 400);
  const direccion = direccion_envio.trim();
  if (direccion.length > 200) throw new AppError('La dirección admite máximo 200 caracteres', 400);
  validarTexto(direccion, 'direccion');

  const c = await carritoSvc.carritoActivo(idUsuario);
  const lineas = c ? await lineasCarrito(c.id_carrito) : [];
  if (!lineas.length) throw new AppError('Su carrito está vacío. Agregue productos antes de pagar', 409);

  const [metodo] = await query('SELECT * FROM metodo_pago WHERE id_metodo_pago = ?', [enteroPositivo(id_metodo_pago, 'El id_metodo_pago')]);
  if (!metodo || metodo.estado_metodo !== 'Activo') throw new AppError('El método de pago no existe o no está activo', 400);
  const numeroClave = validarDatosMetodo(metodo.nombre_metodo, body);

  validarLineas(lineas);

  // Simulación: se rechaza si el número termina en 0000. No se crea pedido y el carrito se conserva.
  if (numeroClave.endsWith('0000')) {
    throw new AppError('Pago rechazado por la entidad (simulación). No se generó el pedido; puede intentarlo de nuevo', 402);
  }

  const numero = await withTransaction(async (conn) => {
    // Bloquea el carrito (evita dos pagos o un cambio de cantidad al mismo tiempo) y vuelve a leer sus líneas
    await carritoSvc.bloquearActivo(conn, c.id_carrito);
    const [actuales] = await conn.query(
      `SELECT ct.id_producto, p.nombre_producto, ct.cantidad, p.cantidad_stock, p.estado_producto
         FROM contiene ct JOIN producto p ON p.id_producto = ct.id_producto
        WHERE ct.id_carrito = ? ORDER BY ct.id_producto FOR UPDATE`, [c.id_carrito]);
    if (!actuales.length) throw new AppError('Su carrito está vacío. Agregue productos antes de pagar', 409);
    for (const l of actuales) {
      if (l.estado_producto !== 'Activo') throw new AppError(`El producto "${l.nombre_producto}" ya no está disponible. Retírelo del carrito`, 409);
      if (l.cantidad > l.cantidad_stock) {
        throw new AppError(`No hay existencias suficientes de "${l.nombre_producto}" (disponibles: ${l.cantidad_stock})`, 409);
      }
      await conn.query('UPDATE producto SET cantidad_stock = cantidad_stock - ? WHERE id_producto = ?', [l.cantidad, l.id_producto]);
    }
    await conn.query(
      `UPDATE carrito SET total_carrito = COALESCE((SELECT SUM(cantidad * precio_unitario) FROM contiene WHERE id_carrito = ?), 0)
        WHERE id_carrito = ?`, [c.id_carrito, c.id_carrito]);
    const [[tot]] = await conn.query('SELECT total_carrito FROM carrito WHERE id_carrito = ?', [c.id_carrito]);
    const [ped] = await conn.query('INSERT INTO pedido (id_carrito, direccion_envio) VALUES (?, ?)', [c.id_carrito, direccion]);
    await conn.query('INSERT INTO pago_simulado (numero_pedido, id_metodo_pago, valor_pago) VALUES (?, ?, ?)',
      [ped.insertId, metodo.id_metodo_pago, tot.total_carrito]);
    return ped.insertId;
  });
  return { mensaje: 'Pago aprobado. Su pedido fue registrado', ...(await obtener(idUsuario, numero)) };
}

async function cabecera(numero) {
  const [p] = await query(
    `SELECT pe.numero_pedido, pe.fecha_pedido, pe.estado_pedido, pe.direccion_envio, pe.id_carrito,
            c.id_usuario, c.total_carrito, u.nombre_usuario, u.correo_usuario,
            ps.valor_pago, ps.estado_pago, ps.fecha_pago, mp.nombre_metodo
       FROM pedido pe JOIN carrito c ON c.id_carrito = pe.id_carrito
       JOIN usuario u ON u.id_usuario = c.id_usuario
       JOIN pago_simulado ps ON ps.numero_pedido = pe.numero_pedido
       JOIN metodo_pago mp ON mp.id_metodo_pago = ps.id_metodo_pago
      WHERE pe.numero_pedido = ?`, [numero]);
  return p;
}

async function obtener(idUsuario, numero) {
  // Un número que no es entero positivo (por ejemplo /pedidos/abc) no existe
  if (!Number.isInteger(numero) || numero <= 0) throw new AppError('El pedido no existe', 404);
  const p = await cabecera(numero);
  if (!p || p.id_usuario !== idUsuario) throw new AppError('El pedido no existe', 404);
  const items = await lineasCarrito(p.id_carrito);
  return {
    numero_pedido: p.numero_pedido, fecha_pedido: p.fecha_pedido, estado_pedido: p.estado_pedido,
    direccion_envio: p.direccion_envio, metodo_pago: p.nombre_metodo,
    pago: { estado_pago: p.estado_pago, valor_pago: p.valor_pago, fecha_pago: p.fecha_pago },
    items: items.map((i) => ({ id_producto: i.id_producto, nombre_producto: i.nombre_producto, cantidad: i.cantidad,
      precio_unitario: i.precio_unitario, subtotal: redondear(i.cantidad * i.precio_unitario) })),
    total: p.total_carrito
  };
}

async function listar(idUsuario) {
  return query(
    `SELECT pe.numero_pedido, pe.fecha_pedido, pe.estado_pedido, ps.valor_pago AS total
       FROM pedido pe JOIN carrito c ON c.id_carrito = pe.id_carrito
       JOIN pago_simulado ps ON ps.numero_pedido = pe.numero_pedido
      WHERE c.id_usuario = ? ORDER BY pe.numero_pedido DESC`, [idUsuario]);
}

// La factura se deriva del pedido (no hay tabla factura en el ER)
async function factura(idUsuario, numero) {
  const p = await obtener(idUsuario, numero);
  const [u] = await query(
    `SELECT u.nombre_usuario, u.correo_usuario FROM pedido pe JOIN carrito c ON c.id_carrito = pe.id_carrito
       JOIN usuario u ON u.id_usuario = c.id_usuario WHERE pe.numero_pedido = ?`, [numero]);
  return { numero_factura: numeroFactura(p.numero_pedido), numero_pedido: p.numero_pedido, fecha: p.fecha_pedido,
    cliente: u, direccion_envio: p.direccion_envio, metodo_pago: p.metodo_pago, items: p.items, total: p.total };
}

const cop = (n) => '$' + Number(n).toLocaleString('es-CO', { minimumFractionDigits: 2, maximumFractionDigits: 2 });

async function facturaPdf(idUsuario, numero) {
  const f = await factura(idUsuario, numero);
  return new Promise((resolve, reject) => {
    const doc = new PDFDocument({ margin: 50 });
    const chunks = [];
    doc.on('data', (c) => chunks.push(c)); doc.on('end', () => resolve(Buffer.concat(chunks))); doc.on('error', reject);
    doc.fontSize(20).text('BIKE STORE', { align: 'center' });
    doc.fontSize(14).text(`Factura ${f.numero_factura}`, { align: 'center' }).moveDown();
    doc.fontSize(11)
      .text(`Pedido No.: ${f.numero_pedido}`).text(`Fecha: ${new Date(f.fecha).toLocaleString('es-CO', { dateStyle: 'long', timeStyle: 'short', timeZone: 'America/Bogota' })}`)
      .text(`Cliente: ${f.cliente.nombre_usuario} (${f.cliente.correo_usuario})`)
      .text(`Dirección de envío: ${f.direccion_envio}`).text(`Método de pago: ${f.metodo_pago}`).moveDown();
    // encabezado de la tabla con columnas fijas (igual que las filas)
    const yh = doc.y;
    doc.font('Helvetica-Bold');
    doc.text('Producto', 50, yh, { width: 230 }); doc.text('Cant.', 280, yh, { width: 50 });
    doc.text('P. unitario', 330, yh, { width: 100 }); doc.text('Subtotal', 430, yh);
    doc.y = yh + doc.currentLineHeight(true) + 4;
    doc.font('Helvetica');
    f.items.forEach((i) => {
      const y = doc.y;
      doc.text(i.nombre_producto, 50, y, { width: 230 });
      doc.text(String(i.cantidad), 280, y, { width: 50 });
      doc.text(cop(i.precio_unitario), 330, y, { width: 100 });
      doc.text(cop(i.subtotal), 430, y);
      // la fila siguiente empieza debajo de lo más alto (un nombre largo ocupa varias líneas)
      doc.y = y + Math.max(doc.heightOfString(i.nombre_producto, { width: 230 }), doc.currentLineHeight(true)) + 4;
    });
    doc.x = 50;
    doc.moveDown().font('Helvetica-Bold').text(`TOTAL: ${cop(f.total)}`, { align: 'right' });
    doc.end();
  });
}

module.exports = { metodosActivos, resumen, pagar, obtener, listar, factura, facturaPdf };
