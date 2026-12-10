// Prueba de humo de toda la API. Uso: con el servidor corriendo -> npm run test:api
const fs = require('fs');
const path = require('path');
// Usa el mismo .env del backend (correo y contraseña del administrador inicial)
require('dotenv').config({ path: path.join(__dirname, '..', '.env'), quiet: true });
const BASE = process.env.BASE_URL || 'http://localhost:3000/api';
const ADMIN = { correo_usuario: process.env.ADMIN_EMAIL || 'admin@bikestore.com', password_usuario: process.env.ADMIN_PASSWORD || 'Admin123*' };
let pass = 0, fail = 0;

async function call(method, url, { token, body, form, raw } = {}) {
  const headers = {};
  if (token) headers.Authorization = `Bearer ${token}`;
  let payload;
  if (form) payload = form; else if (body) { headers['Content-Type'] = 'application/json'; payload = JSON.stringify(body); }
  const res = await fetch(BASE + url, { method, headers, body: payload });
  if (raw) return { status: res.status, buf: Buffer.from(await res.arrayBuffer()), type: res.headers.get('content-type') };
  let data = {}; try { data = await res.json(); } catch {}
  return { status: res.status, data };
}
function check(nombre, cond, extra = '') {
  if (cond) { pass++; console.log(`  OK   ${nombre}`); } else { fail++; console.log(`  FALLA ${nombre} ${extra}`); }
}
const imgForm = (campos, archivo = 'ejemplo-casco.png', mime = 'image/png') => {
  const f = new FormData();
  Object.entries(campos).forEach(([k, v]) => f.append(k, String(v)));
  const p = path.join(__dirname, '..', '..', 'frontend', 'public', 'img', 'productos', 'ejemplo-casco.png');
  f.append('imagen_producto', new Blob([fs.readFileSync(p)], { type: mime }), archivo);
  return f;
};

(async () => {
  const sufijo = Date.now();
  const correo = `cliente${sufijo}@correo.com`;
  const PW = 'Cliente123*';

  console.log('\n[Salud y catálogo público]');
  let r = await call('GET', '/health'); check('GET /health', r.status === 200);
  r = await call('GET', '/catalogo'); check('catálogo sin sesión', r.status === 200 && r.data.productos.length >= 1);
  check('disponibilidad calculada', r.data.productos.some((p) => p.disponibilidad === 'Agotado') && r.data.productos.some((p) => p.disponibilidad === 'Disponible'));
  r = await call('GET', '/catalogo?orden=precio_asc'); check('orden precio_asc', r.data.productos[0].precio_producto <= r.data.productos[1].precio_producto);
  r = await call('GET', '/catalogo?orden=precio_desc'); check('orden precio_desc', r.data.productos[0].precio_producto >= r.data.productos[1].precio_producto);
  r = await call('GET', '/catalogo?categoria=2'); check('filtro por categoría', r.data.productos.every((p) => p.id_categoria === 2));
  r = await call('GET', '/catalogo?buscar=zzzzz'); check('búsqueda sin resultados', r.status === 200 && r.data.total === 0);
  r = await call('GET', '/catalogo?buscar=_'); check('búsqueda con _ o % no actúa como comodín', r.status === 200 && r.data.total === 0);
  r = await call('GET', '/catalogo?orden=precio_asc');
  check('orden por precio con empate por nombre', r.data.productos.every((p, i, a) => !i || Number(a[i - 1].precio_producto) < Number(p.precio_producto) || (Number(a[i - 1].precio_producto) === Number(p.precio_producto) && a[i - 1].nombre_producto.localeCompare(p.nombre_producto) <= 0)));
  r = await call('GET', '/catalogo/categorias'); check('categorías activas', r.data.categorias.length >= 1);
  const idDetalle = (await call('GET', '/catalogo')).data.productos[0].id_producto; // cualquier producto activo
  r = await call('GET', `/catalogo/${idDetalle}`); check('detalle de producto', r.status === 200 && r.data.producto.id_producto === idDetalle);
  r = await call('GET', '/catalogo/99999'); check('detalle inexistente 404', r.status === 404);
  r = await call('GET', '/catalogo/abc'); check('detalle con id no numérico 404 (no 500)', r.status === 404);

  console.log('\n[Registro HU 01]');
  r = await call('GET', '/auth/preguntas'); check('lista de 5 preguntas', r.data.preguntas.length === 5);
  r = await call('POST', '/auth/registro', { body: { nombre_usuario: 'Cliente Prueba' } }); check('registro incompleto 400', r.status === 400);
  r = await call('POST', '/auth/registro', { body: { nombre_usuario: 'X', correo_usuario: 'mal', password_usuario: PW, id_pregunta: 1, respuesta_usuario: 'Rocky' } }); check('correo inválido 400', r.status === 400);
  r = await call('POST', '/auth/registro', { body: { nombre_usuario: 'X', correo_usuario: correo, password_usuario: 'abc', id_pregunta: 1, respuesta_usuario: 'Rocky' } }); check('contraseña débil 400', r.status === 400);
  r = await call('POST', '/auth/registro', { body: { nombre_usuario: 'X', correo_usuario: correo, password_usuario: 'Aa1*' + 'x'.repeat(61), id_pregunta: 1, respuesta_usuario: 'Rocky' } }); check('contraseña de 65 caracteres 400', r.status === 400 && /máximo 64/.test(r.data.message));
  r = await call('POST', '/auth/registro', { body: { nombre_usuario: 'X', correo_usuario: correo, password_usuario: PW, id_pregunta: 1, respuesta_usuario: 'ab' } }); check('respuesta corta 400', r.status === 400);
  r = await call('POST', '/auth/registro', { body: { nombre_usuario: 'N'.repeat(101), correo_usuario: correo, password_usuario: PW, id_pregunta: 1, respuesta_usuario: 'Rocky' } }); check('nombre de 101 caracteres 400 (no 500)', r.status === 400);
  r = await call('POST', '/auth/registro', { body: { nombre_usuario: 'X', correo_usuario: 'a'.repeat(110) + '@correo.com', password_usuario: PW, id_pregunta: 1, respuesta_usuario: 'Rocky' } }); check('correo de 121 caracteres 400 (no 500)', r.status === 400);
  r = await call('POST', '/auth/registro', { body: { nombre_usuario: 'Ana Pérez 2', correo_usuario: correo, password_usuario: PW, id_pregunta: 1, respuesta_usuario: 'Rocky' } }); check('nombre con números 400', r.status === 400 && /solo puede tener letras/.test(r.data.message));
  r = await call('POST', '/auth/registro', { body: { nombre_usuario: 'Ana_Pérez', correo_usuario: correo, password_usuario: PW, id_pregunta: 1, respuesta_usuario: 'Rocky' } }); check('nombre con caracteres especiales 400', r.status === 400 && /solo puede tener letras/.test(r.data.message));
  r = await call('POST', '/auth/registro', { body: { nombre_usuario: 'X', correo_usuario: '!#$%^&*()<>@x.com', password_usuario: PW, id_pregunta: 1, respuesta_usuario: 'Rocky' } }); check('correo con caracteres especiales 400', r.status === 400);
  r = await call('POST', '/auth/registro', { body: { nombre_usuario: 'X', correo_usuario: correo, password_usuario: PW, id_pregunta: 1, respuesta_usuario: 'r'.repeat(65) } }); check('respuesta de 65 caracteres 400', r.status === 400 && /máximo 64/.test(r.data.message));
  r = await call('POST', '/auth/registro', { body: { nombre_usuario: 'X', correo_usuario: correo, password_usuario: PW, id_pregunta: '1abc', respuesta_usuario: 'Rocky' } }); check('id_pregunta no numérico 400 (no 500)', r.status === 400);
  r = await call('POST', '/auth/registro', { body: { nombre_usuario: 'Cliente Prueba', correo_usuario: correo, password_usuario: PW, id_pregunta: 1, respuesta_usuario: '  Rocky ' } }); check('registro exitoso 201', r.status === 201);
  r = await call('POST', '/auth/registro', { body: { nombre_usuario: 'Cliente Prueba', correo_usuario: correo, password_usuario: PW, id_pregunta: 1, respuesta_usuario: 'Rocky' } }); check('correo duplicado 409', r.status === 409);

  console.log('\n[Login HU 02]');
  r = await call('POST', '/auth/login', { body: { correo_usuario: correo, password_usuario: 'Incorrecta1*' } }); check('credenciales incorrectas 401', r.status === 401);
  r = await call('POST', '/auth/login', { body: { correo_usuario: correo } }); check('login incompleto 400', r.status === 400);
  r = await call('POST', '/auth/login', { body: { correo_usuario: correo, password_usuario: { a: 1 } } }); check('login con contraseña que no es texto 401 (no 500)', r.status === 401);
  r = await call('POST', '/auth/login', { body: { correo_usuario: correo, password_usuario: PW } });
  check('login cliente + redirección', r.status === 200 && r.data.redireccion === '/catalogo');
  const tc = r.data.token;
  r = await call('POST', '/auth/login', { body: ADMIN });
  check('login admin + redirección', r.status === 200 && r.data.redireccion === '/admin/tablero', JSON.stringify(r.data));
  const ta = r.data.token;
  r = await call('GET', '/auth/perfil', { token: tc }); check('perfil', r.status === 200 && r.data.usuario.correo_usuario === correo);
  r = await call('GET', '/auth/perfil'); check('sin token 401', r.status === 401);

  console.log('\n[Control de acceso por rol]');
  r = await call('GET', '/admin/productos', { token: tc }); check('cliente no entra a /admin 403', r.status === 403);
  r = await call('GET', '/carrito', { token: ta }); check('admin no usa carrito 403', r.status === 403);
  r = await call('GET', '/admin/productos/abc', { token: ta }); check('admin: producto con id no numérico 404 (no 500)', r.status === 404);
  r = await call('PATCH', '/admin/usuarios/abc/estado', { token: ta, body: { estado_usuario: 'Activo' } }); check('admin: usuario con id no numérico 404 (no 500)', r.status === 404);
  r = await call('GET', '/admin/productos?categoria=abc', { token: ta }); check('admin: filtro de categoría no numérico 400 (no 500)', r.status === 400);

  console.log('\n[Recuperación de contraseña HU 03]');
  r = await call('POST', '/auth/recuperar/pregunta', { body: { correo_usuario: 'noexiste@x.com' } }); check('correo inexistente 404', r.status === 404);
  r = await call('POST', '/auth/recuperar/pregunta', { body: { correo_usuario: correo } }); check('devuelve la pregunta', r.status === 200 && r.data.texto_pregunta);
  r = await call('POST', '/auth/recuperar/verificar', { body: { correo_usuario: correo, respuesta_usuario: 'mal1' } }); check('1er fallo 401 (quedan 2)', r.status === 401 && /2 intento/.test(r.data.message), r.data.message);
  r = await call('POST', '/auth/recuperar/verificar', { body: { correo_usuario: correo, respuesta_usuario: 'mal2' } }); check('2do fallo 401 (queda 1)', r.status === 401);
  r = await call('POST', '/auth/recuperar/verificar', { body: { correo_usuario: correo, respuesta_usuario: 'mal3' } }); check('3er fallo bloquea 429', r.status === 429);
  r = await call('POST', '/auth/recuperar/verificar', { body: { correo_usuario: correo, respuesta_usuario: 'rocky' } }); check('bloqueado incluso con respuesta correcta 429', r.status === 429);
  // Se simula el paso de los 15 minutos con SQL (lo hace el script de pruebas del README opcionalmente)
  if (process.env.DESBLOQUEAR_SQL) {
    require('child_process').execSync(process.env.DESBLOQUEAR_SQL.replace('{correo}', correo));
    r = await call('POST', '/auth/recuperar/verificar', { body: { correo_usuario: correo, respuesta_usuario: ' ROCKY ' } });
    check('tras el bloqueo, respuesta correcta (sin importar mayúsculas)', r.status === 200 && r.data.token_recuperacion);
    const tr = r.data.token_recuperacion;
    r = await call('POST', '/auth/recuperar/restablecer', { body: { token_recuperacion: tr, password_nueva: 'floja' } }); check('nueva contraseña débil 400', r.status === 400);
    r = await call('POST', '/auth/recuperar/restablecer', { body: { token_recuperacion: tr, password_nueva: 'Nueva456#' } }); check('restablecer 200', r.status === 200);
    r = await call('POST', '/auth/login', { body: { correo_usuario: correo, password_usuario: 'Nueva456#' } }); check('login con nueva contraseña', r.status === 200);
  }

  console.log('\n[Carrito HU 05]');
  r = await call('GET', '/carrito', { token: tc }); check('carrito vacío', r.status === 200 && r.data.carrito.items.length === 0);
  r = await call('POST', '/carrito/items', { token: tc, body: { id_producto: 5, cantidad: 1 } }); check('producto agotado 409', r.status === 409);
  r = await call('POST', '/carrito/items', { token: tc, body: { id_producto: 99999, cantidad: 1 } }); check('producto inexistente 404', r.status === 404);
  r = await call('POST', '/carrito/items', { token: tc, body: { id_producto: 4, cantidad: 9 } }); check('supera stock 409', r.status === 409);
  r = await call('POST', '/carrito/items', { token: tc, body: { id_producto: 3, cantidad: 2 } }); check('agregar casco x2', r.status === 201 && r.data.carrito.total_carrito === 370000);
  r = await call('POST', '/carrito/items', { token: tc, body: { id_producto: 3, cantidad: 1 } }); check('agregar mismo producto suma cantidad', r.data.carrito.items[0].cantidad === 3);
  r = await call('POST', '/carrito/items', { token: tc, body: { id_producto: 4, cantidad: 1 } }); check('segundo producto', r.data.carrito.items.length === 2);
  r = await call('PUT', '/carrito/items/3', { token: tc, body: { cantidad: 99 } }); check('modificar sobre stock 409', r.status === 409);
  r = await call('PUT', '/carrito/items/3', { token: tc, body: { cantidad: 0 } }); check('cantidad 0 inválida 400', r.status === 400);
  r = await call('PUT', '/carrito/items/3', { token: tc, body: { cantidad: true } }); check('cantidad true no cuenta como 1 (400)', r.status === 400);
  r = await call('PUT', '/carrito/items/3', { token: tc, body: { cantidad: [1] } }); check('cantidad [1] no cuenta como 1 (400)', r.status === 400);
  r = await call('PUT', '/carrito/items/3', { token: tc, body: { cantidad: 2 } }); check('modificar cantidad y total', r.status === 200 && r.data.carrito.total_carrito === 185000 * 2 + 45000);
  r = await call('DELETE', '/carrito/items/4', { token: tc }); check('eliminar producto', r.status === 200 && r.data.carrito.items.length === 1 && r.data.carrito.total_carrito === 370000);
  // El carrito se conserva al cerrar sesión: con un inicio de sesión nuevo siguen los mismos productos
  let rl = await call('POST', '/auth/login', { body: { correo_usuario: correo, password_usuario: PW } });
  if (rl.status !== 200) rl = await call('POST', '/auth/login', { body: { correo_usuario: correo, password_usuario: 'Nueva456#' } });
  r = await call('GET', '/carrito', { token: rl.data.token });
  check('carrito se conserva al volver a iniciar sesión', r.status === 200 && r.data.carrito.items.length === 1 && r.data.carrito.items[0].id_producto === 3 && r.data.carrito.total_carrito === 370000);

  console.log('\n[Pago y pedido HU 06]');
  r = await call('GET', '/pedidos/metodos-pago', { token: tc }); check('2 métodos de pago (tarjeta y Nequi, sin PSE)', r.data.metodos_pago.length === 2 && !r.data.metodos_pago.some((m) => m.nombre_metodo === 'PSE'));
  const stockAntes = (await call('GET', '/catalogo/3')).data.producto.cantidad_stock;
  r = await call('GET', '/pedidos/resumen', { token: tc }); check('resumen del pedido', r.status === 200 && r.data.resumen.total_a_pagar === 370000);
  r = await call('POST', '/pedidos/pagar', { token: tc, body: { id_metodo_pago: 1 } }); check('pago incompleto 400', r.status === 400);
  r = await call('POST', '/pedidos/pagar', { token: tc, body: { id_metodo_pago: 1, direccion_envio: 'Calle 1 # 2-3', numero_tarjeta: '4111111111110000', nombre_titular: 'Cliente', fecha_vencimiento: '12/39', codigo_seguridad: '123' } });
  check('pago rechazado (termina en 0000) 402, sin pedido', r.status === 402);
  r = await call('GET', '/pedidos', { token: tc }); check('sigue sin pedidos', r.data.pedidos.length === 0);
  r = await call('POST', '/pedidos/pagar', { token: tc, body: { id_metodo_pago: 2, direccion_envio: 'Calle 1 # 2-3', numero_celular: '123' } }); check('celular inválido 400', r.status === 400);
  r = await call('POST', '/pedidos/pagar', { token: tc, body: { id_metodo_pago: 1, direccion_envio: 'Calle 1 # 2-3', numero_tarjeta: '4111111111111111', nombre_titular: '12345', fecha_vencimiento: '12/39', codigo_seguridad: '123' } }); check('titular con números 400', r.status === 400 && /titular/.test(r.data.message));
  r = await call('POST', '/pedidos/pagar', { token: tc, body: { id_metodo_pago: 2, direccion_envio: '<script>alert(1)</script>', numero_celular: '3001234567' } }); check('dirección con < > o código 400', r.status === 400);
  r = await call('POST', '/pedidos/pagar', { token: tc, body: { id_metodo_pago: 2, direccion_envio: 'Calle 1 # 2-3', numero_celular: ['3001234567'] } }); check('celular que no es texto 400', r.status === 400);
  r = await call('POST', '/pedidos/pagar', { token: tc, body: { id_metodo_pago: 2, direccion_envio: { calle: 1 }, numero_celular: '3001234567' } }); check('dirección que no es texto 400 (no se guarda [object Object])', r.status === 400);
  r = await call('POST', '/pedidos/pagar', { token: tc, body: { id_metodo_pago: 2, direccion_envio: 'Calle 1 # 2-3', numero_celular: '3001234567' } });
  check('pago Nequi aprobado 201', r.status === 201 && r.data.pedido.estado_pedido === 'Pagado' && r.data.pedido.metodo_pago === 'Nequi', JSON.stringify(r.data));
  const numero = r.data.pedido.numero_pedido;
  check('número de pedido asignado', Number.isInteger(numero));
  r = await call('GET', '/catalogo/3'); check('stock descontado (-2 unidades)', r.data.producto.cantidad_stock === stockAntes - 2);
  r = await call('GET', '/pedidos/resumen', { token: tc }); check('carrito pagado ya no cuenta (409 vacío)', r.status === 409);
  r = await call('GET', `/pedidos/${numero}`, { token: tc }); check('detalle del pedido', r.status === 200 && r.data.pedido.total === 370000);
  r = await call('GET', `/pedidos/${numero}/factura`, { token: tc }); check('factura JSON con número propio', r.status === 200 && /^FAC-/.test(r.data.factura.numero_factura));
  r = await call('GET', `/pedidos/${numero}/factura/pdf`, { token: tc, raw: true }); check('factura PDF', r.status === 200 && r.buf.slice(0, 4).toString() === '%PDF');
  r = await call('GET', '/pedidos/99999', { token: tc }); check('pedido ajeno/inexistente 404', r.status === 404);
  r = await call('GET', '/pedidos/abc/factura', { token: tc }); check('factura con número no numérico 404 (no 500)', r.status === 404);
  // segundo pedido con tarjeta
  await call('POST', '/carrito/items', { token: tc, body: { id_producto: 6, cantidad: 1 } });
  r = await call('POST', '/pedidos/pagar', { token: tc, body: { id_metodo_pago: 1, direccion_envio: 'Carrera 5 # 6-7', numero_tarjeta: '4111 1111 1111 1111', nombre_titular: 'Cliente Prueba', fecha_vencimiento: '12/39', codigo_seguridad: '123' } });
  check('segundo pedido (tarjeta) con otro número', r.status === 201 && r.data.pedido.numero_pedido !== numero, JSON.stringify(r.data));
  // pago doble al mismo tiempo y cambio de cantidad mientras se paga: solo un pedido, carrito pagado intacto (RN-08)
  await call('POST', '/carrito/items', { token: tc, body: { id_producto: 6, cantidad: 1 } });
  const nequi = { id_metodo_pago: 2, direccion_envio: 'Calle 1 # 2-3', numero_celular: '3001234567' };
  const dobles = await Promise.all([call('POST', '/pedidos/pagar', { token: tc, body: nequi }), call('POST', '/pedidos/pagar', { token: tc, body: nequi }), call('PUT', '/carrito/items/6', { token: tc, body: { cantidad: 2 } })]);
  const pagos = dobles.slice(0, 2).map((x) => x.status).sort().join(',');
  check('pago doble simultáneo: uno 201 y otro 409', pagos === '201,409', pagos);
  const pagado = dobles.find((x) => x.status === 201).data.pedido;
  r = await call('GET', `/pedidos/${pagado.numero_pedido}`, { token: tc });
  check('pedido pagado no cambia (total = valor pagado)', r.data.pedido.total === r.data.pedido.pago.valor_pago && r.data.pedido.items.reduce((s, i) => s + i.cantidad * i.precio_unitario, 0) === r.data.pedido.total, JSON.stringify(r.data.pedido));

  console.log('\n[Admin: categorías HU 19]');
  r = await call('POST', '/admin/categorias', { token: ta, body: { nombre_categoria: `Cat${sufijo}` } }); check('crear categoría no permitido 403', r.status === 403, JSON.stringify(r.data));
  r = await call('PUT', '/admin/categorias/1', { token: ta, body: { nombre_categoria: { a: 1 } } }); check('nombre de categoría que no es texto 400 (no se renombra a [object Object])', r.status === 400);
  r = await call('GET', '/admin/categorias', { token: ta });
  check('categorías con precio mínimo', r.data.categorias.find((c) => c.id_categoria === 1).precio_minimo === 150000 && r.data.categorias.find((c) => c.id_categoria === 2).precio_minimo === 30000);
  // Categoría temporal solo para probar reglas (se crea directo en la BD y la borra limpiar-pruebas.js)
  const { pool } = require('../src/config/db');
  const [ins] = await pool.query('INSERT INTO categoria (nombre_categoria) VALUES (?)', [`Cat${sufijo}`]);
  const idCat = ins.insertId;
  r = await call('PUT', `/admin/categorias/${idCat}`, { token: ta, body: {} }); check('categoría sin nombre 400', r.status === 400);
  r = await call('PUT', `/admin/categorias/${idCat}`, { token: ta, body: { nombre_categoria: `Cat${sufijo}b` } }); check('categoría con números 400', r.status === 400);
  r = await call('PUT', `/admin/categorias/${idCat}`, { token: ta, body: { nombre_categoria: 'Cat <b>😀' } }); check('categoría con emoji o < > 400', r.status === 400);
  const catLetras = 'Cat ' + String(sufijo).replace(/\d/g, (d) => 'abcdefghij'[d]);
  r = await call('PUT', `/admin/categorias/${idCat}`, { token: ta, body: { nombre_categoria: catLetras } }); check('actualizar categoría', r.status === 200);
  await pool.query('UPDATE categoria SET nombre_categoria = ? WHERE id_categoria = ?', [`Cat${sufijo}b`, idCat]); // para que limpiar-pruebas la encuentre
  r = await call('PATCH', '/admin/categorias/1/inactivar', { token: ta }); check('categoría con productos activos no se inactiva 409', r.status === 409);

  console.log('\n[Admin: productos con imagen HU 07/09/10/20]');
  r = await call('POST', '/admin/productos', { token: ta, form: imgForm({ nombre_producto: `Prod${sufijo}`, descripcion_producto: 'Prueba', precio_producto: 0, cantidad_stock: 5, id_categoria: idCat }) }); check('precio 0 rechazado 400', r.status === 400);
  r = await call('POST', '/admin/productos', { token: ta, form: imgForm({ nombre_producto: `Prod${sufijo}`, descripcion_producto: 'Prueba', precio_producto: 100000000, cantidad_stock: 5, id_categoria: idCat }) }); check('precio sobre 99.999.999,99 rechazado 400', r.status === 400 && /máximo permitido/.test(r.data.message));
  r = await call('POST', '/admin/productos', { token: ta, form: imgForm({ nombre_producto: `Prod${sufijo}`, descripcion_producto: 'Prueba', precio_producto: 10.001, cantidad_stock: 5, id_categoria: idCat }) }); check('precio con 3 decimales rechazado 400', r.status === 400);
  r = await call('POST', '/admin/productos', { token: ta, body: { nombre_producto: 'Bici 😀 <b>', descripcion_producto: 'Prueba', precio_producto: 20000, cantidad_stock: 5, id_categoria: idCat, imagen_enlace: 'https://ejemplo.com/a.jpg' } }); check('nombre de producto con emoji o < > 400', r.status === 400);
  r = await call('POST', '/admin/productos', { token: ta, body: { nombre_producto: `Prod${sufijo}`, descripcion_producto: 'Prueba', precio_producto: '0x4E20', cantidad_stock: '1e3', id_categoria: idCat, imagen_enlace: 'https://ejemplo.com/a.jpg' } }); check('precio o cantidad en hexadecimal o exponente 400', r.status === 400);
  r = await call('POST', '/admin/productos', { token: ta, body: { nombre_producto: { a: 1 }, descripcion_producto: 'Prueba', precio_producto: 20000, cantidad_stock: 5, id_categoria: idCat, imagen_enlace: 'https://ejemplo.com/a.jpg' } }); check('nombre que no es texto 400 (no se crea [object Object])', r.status === 400);
  r = await call('POST', '/admin/productos', { token: ta, body: { nombre_producto: `Prod${sufijo}`, descripcion_producto: 'Prueba', precio_producto: 20000, cantidad_stock: true, id_categoria: idCat, imagen_enlace: 'https://ejemplo.com/a.jpg' } }); check('cantidad true rechazada 400', r.status === 400);
  r = await call('POST', '/admin/productos', { token: ta, form: imgForm({ nombre_producto: `Prod${sufijo}`, descripcion_producto: 'Prueba', precio_producto: 10000, cantidad_stock: -1, id_categoria: idCat }) }); check('cantidad negativa rechazada 400', r.status === 400);
  r = await call('POST', '/admin/productos', { token: ta, form: imgForm({ nombre_producto: `Prod${sufijo}`, descripcion_producto: 'Prueba', precio_producto: 10000, cantidad_stock: 5, id_categoria: idCat }, 'doc.gif', 'image/gif') }); check('formato GIF rechazado 400', r.status === 400);
  const f0 = new FormData(); ['nombre_producto', 'descripcion_producto', 'precio_producto', 'cantidad_stock', 'id_categoria'].forEach((k, i) => f0.append(k, [`P${sufijo}`, 'd', 10, 1, idCat][i]));
  r = await call('POST', '/admin/productos', { token: ta, form: f0 }); check('sin imagen 400', r.status === 400);
  r = await call('POST', '/admin/productos', { token: ta, form: imgForm({ nombre_producto: `Prod${sufijo}`, descripcion_producto: 'Producto de prueba', precio_producto: 99000, cantidad_stock: 3, id_categoria: idCat }) });
  check('crear producto con imagen 201', r.status === 201 && /^uploads\/productos\//.test(r.data.producto.imagen_producto), JSON.stringify(r.data));
  const idProd = r.data.producto.id_producto; const img1 = r.data.producto.imagen_producto;
  check('el archivo existe en uploads', fs.existsSync(path.join(__dirname, '..', img1)));
  const ri = await fetch(`${BASE.replace('/api', '')}/${img1}`); check('imagen servida por /uploads', ri.status === 200);
  r = await call('POST', '/admin/productos', { token: ta, form: imgForm({ nombre_producto: `Prod${sufijo}`, descripcion_producto: 'x', precio_producto: 10000, cantidad_stock: 1, id_categoria: idCat }) }); check('nombre repetido 409', r.status === 409);
  r = await call('PUT', `/admin/productos/${idProd}`, { token: ta, form: imgForm({ precio_producto: 120000, cantidad_stock: 2 }) });
  check('actualizar producto y reemplazar imagen', r.status === 200 && r.data.producto.precio_producto === 120000 && r.data.producto.imagen_producto !== img1);
  check('imagen anterior eliminada', !fs.existsSync(path.join(__dirname, '..', img1)));
  // Imagen por enlace (https) en vez de archivo
  const URL_IMG = 'https://cdn.shopify.com/s/files/1/0286/1214/files/RD0013.jpg';
  const img2 = r.data.producto.imagen_producto;
  r = await call('PUT', `/admin/productos/${idProd}`, { token: ta, body: { imagen_enlace: 'http://ejemplo.com/a.jpg' } }); check('enlace sin https rechazado 400', r.status === 400 && /https/.test(r.data.message));
  r = await call('PUT', `/admin/productos/${idProd}`, { token: ta, body: { imagen_enlace: 'https://' + 'a'.repeat(260) + '.jpg' } }); check('enlace de más de 255 caracteres 400', r.status === 400);
  r = await call('PUT', `/admin/productos/${idProd}`, { token: ta, body: { cantidad_stock: '' } }); check('actualizar con cantidad vacía 400 (no queda en 0)', r.status === 400);
  r = await call('PUT', `/admin/productos/${idProd}`, { token: ta, form: imgForm({ imagen_enlace: URL_IMG }) }); check('enlace y archivo a la vez 400', r.status === 400 && /solo una opción/.test(r.data.message));
  r = await call('PUT', `/admin/productos/${idProd}`, { token: ta, body: { imagen_enlace: URL_IMG } });
  check('actualizar imagen con enlace https', r.status === 200 && r.data.producto.imagen_producto === URL_IMG && r.data.producto.imagen_url === URL_IMG, JSON.stringify(r.data));
  check('archivo anterior eliminado al pasar a enlace', !fs.existsSync(path.join(__dirname, '..', img2)));
  const fl = new FormData(); Object.entries({ nombre_producto: `P${sufijo}`, descripcion_producto: 'Prueba enlace', precio_producto: 99000, cantidad_stock: 1, id_categoria: idCat, imagen_enlace: URL_IMG }).forEach(([k, v]) => fl.append(k, String(v)));
  r = await call('POST', '/admin/productos', { token: ta, form: fl }); check('crear producto con enlace de imagen 201', r.status === 201 && r.data.producto.imagen_producto === URL_IMG, JSON.stringify(r.data));
  if (r.status === 201) await call('PATCH', `/admin/productos/${r.data.producto.id_producto}/inactivar`, { token: ta });
  r = await call('PUT', `/admin/productos/${idProd}`, { token: ta, body: { precio_producto: -5 } }); check('actualizar con precio negativo 400', r.status === 400);
  r = await call('POST', '/admin/productos', { token: ta, form: imgForm({ nombre_producto: `P${sufijo}`, descripcion_producto: 'Prueba', precio_producto: 100000, cantidad_stock: 1, id_categoria: 1 }) });
  check('bicicleta bajo $150.000 rechazada 400', r.status === 400 && /mínimo para Bicicletas es \$150\.000/.test(r.data.message), JSON.stringify(r.data));
  r = await call('POST', '/admin/productos', { token: ta, form: imgForm({ nombre_producto: `P${sufijo}`, descripcion_producto: 'Prueba', precio_producto: 1, cantidad_stock: 1, id_categoria: 3 }) });
  check('accesorio de $1 rechazado 400', r.status === 400 && /mínimo/.test(r.data.message));
  r = await call('PUT', `/admin/productos/${idProd}`, { token: ta, body: { id_categoria: 1 } }); check('pasar a Bicicletas con precio bajo 400', r.status === 400 && /mínimo/.test(r.data.message));
  r = await call('GET', '/catalogo'); check('producto nuevo visible en catálogo', r.data.productos.some((p) => p.id_producto === idProd));
  r = await call('POST', '/carrito/items', { token: tc, body: { id_producto: idProd, cantidad: 1 } }); check('cliente agrega el producto antes de que se inactive', r.status === 201, JSON.stringify(r.data));
  r = await call('PATCH', `/admin/productos/${idProd}/inactivar`, { token: ta }); check('inactivar producto', r.status === 200 && r.data.producto.estado_producto === 'Inactivo');
  r = await call('PUT', `/carrito/items/${idProd}`, { token: tc, body: { cantidad: 1 } }); check('no se cambia la cantidad de un producto inactivo 409', r.status === 409 && /ya no está disponible/.test(r.data.message));
  r = await call('GET', '/pedidos/resumen', { token: tc }); check('el resumen avisa antes de pagar que un producto ya no está disponible 409', r.status === 409 && /ya no está disponible/.test(r.data.message));
  r = await call('DELETE', `/carrito/items/${idProd}`, { token: tc }); check('el producto inactivo sí se puede retirar del carrito', r.status === 200);
  r = await call('GET', '/catalogo'); check('inactivo no aparece en catálogo', !r.data.productos.some((p) => p.id_producto === idProd));
  r = await call('PATCH', `/admin/categorias/${idCat}/inactivar`, { token: ta }); check('inactivar categoría sin productos activos', r.status === 200);
  r = await call('PATCH', `/admin/productos/${idProd}/activar`, { token: ta }); check('no reactiva con categoría inactiva 409', r.status === 409);
  await call('PATCH', `/admin/categorias/${idCat}/activar`, { token: ta });
  r = await call('PATCH', `/admin/productos/${idProd}/activar`, { token: ta }); check('reactivar producto', r.status === 200);
  r = await call('GET', '/admin/productos?estado=Inactivo', { token: ta }); check('listar productos por estado', r.status === 200);

  console.log('\n[Admin: usuarios HU 15-18]');
  r = await call('GET', '/admin/usuarios', { token: ta }); check('listar usuarios', r.status === 200 && r.data.usuarios.length >= 2);
  r = await call('GET', `/admin/usuarios?buscar=cliente${sufijo}`, { token: ta }); check('buscar usuario', r.data.usuarios.length === 1);
  const idCli = r.data.usuarios[0].id_usuario;
  const adminId = (await call('GET', '/auth/perfil', { token: ta })).data.usuario.id_usuario;
  r = await call('PATCH', `/admin/usuarios/${idCli}/rol`, { token: ta, body: { rol_usuario: 'Cliente' } }); check('mismo rol 409', r.status === 409);
  r = await call('PATCH', `/admin/usuarios/${adminId}/estado`, { token: ta, body: { estado_usuario: 'Inactivo' } }); check('admin no se desactiva a sí mismo 409', r.status === 409 && /propia cuenta/.test(r.data.message));
  r = await call('PATCH', `/admin/usuarios/${adminId}/rol`, { token: ta, body: { rol_usuario: 'Cliente' } }); check('conserva al menos un administrador 409', r.status === 409);
  r = await call('PATCH', `/admin/usuarios/${idCli}/estado`, { token: ta, body: { estado_usuario: 'Inactivo' } }); check('inactivar cliente', r.status === 200);
  r = await call('POST', '/auth/login', { body: { correo_usuario: correo, password_usuario: process.env.DESBLOQUEAR_SQL ? 'Nueva456#' : PW } }); check('cuenta inactiva no inicia sesión 403', r.status === 403);
  r = await call('GET', '/carrito', { token: tc }); check('token de cuenta inactiva 403', r.status === 403);
  r = await call('PATCH', `/admin/usuarios/${idCli}/estado`, { token: ta, body: { estado_usuario: 'Activo' } }); check('reactivar cuenta', r.status === 200);
  r = await call('PATCH', `/admin/usuarios/${idCli}/rol`, { token: ta, body: { rol_usuario: 'Administrador' } }); check('asignar rol', r.status === 200 && r.data.usuario.rol_usuario === 'Administrador');
  await call('PATCH', `/admin/usuarios/${idCli}/rol`, { token: ta, body: { rol_usuario: 'Cliente' } });

  console.log('\n[Admin: tablero, alertas e informes HU 11-14, 22]');
  r = await call('GET', '/admin/tablero', { token: ta }); check('tablero', r.status === 200 && r.data.tablero.cantidad_pedidos >= 2 && r.data.tablero.total_ventas >= 370000);
  r = await call('GET', '/admin/alertas', { token: ta }); check('alertas Agotado y Existencias bajas', r.data.alertas.some((a) => a.alerta === 'Agotado') && r.data.alertas.some((a) => a.alerta === 'Existencias bajas'));
  r = await call('GET', '/admin/informes/ventas', { token: ta }); check('informe de ventas', r.status === 200 && r.data.informe.total_ventas > 0);
  r = await call('GET', '/admin/informes/ventas?id_categoria=2', { token: ta }); check('ventas filtradas por categoría', r.data.informe.total_ventas >= 370000);
  r = await call('GET', '/admin/informes/productos-mas-vendidos', { token: ta }); check('productos más vendidos', r.data.informe.productos.length >= 1);
  r = await call('GET', '/admin/informes/pedidos?fecha_inicio=2000-01-01&fecha_fin=2100-01-01', { token: ta }); check('informe de pedidos con rango', r.data.informe.cantidad_pedidos >= 2);
  r = await call('GET', '/admin/informes/ventas?fecha_inicio=2030-01-02&fecha_fin=2030-01-01', { token: ta }); check('rango inválido 400', r.status === 400 && /fecha inicial/.test(r.data.message));
  r = await call('GET', '/admin/informes/ventas?fecha_inicio=2026-02-30', { token: ta }); check('fecha que no existe (30 de febrero) 400', r.status === 400);
  r = await call('GET', '/admin/informes/ventas?fecha_fin=2026-13-01', { token: ta }); check('mes 13 no existe 400', r.status === 400);
  r = await call('GET', '/admin/informes/ventas?fecha_inicio=2024-02-29&fecha_fin=2024-03-01', { token: ta }); check('29 de febrero en año bisiesto sí es válido', r.status === 200);
  r = await call('GET', '/admin/informes/ventas?fecha_inicio=2001-01-01&fecha_fin=2001-01-02', { token: ta }); check('sin datos -> mensaje', r.status === 200 && r.data.informe.mensaje);
  r = await call('GET', '/admin/informes/exportar?tipo=ventas&formato=excel', { token: ta, raw: true }); check('exportar Excel', r.status === 200 && r.buf.slice(0, 2).toString() === 'PK');
  r = await call('GET', '/admin/informes/exportar?tipo=productos-mas-vendidos&formato=pdf', { token: ta, raw: true }); check('exportar PDF', r.status === 200 && r.buf.slice(0, 4).toString() === '%PDF');
  r = await call('GET', '/admin/informes/exportar?tipo=pedidos&formato=xml', { token: ta }); check('formato inválido 400', r.status === 400);

  console.log(`\nResultado: ${pass} correctas, ${fail} con falla`);
  // Deja la base como estaba: borra clientes, pedidos, categorías y productos de esta prueba
  if (!process.env.CONSERVAR_DATOS_PRUEBA) {
    try { console.log('Datos de prueba borrados:', await require('./limpiar-pruebas').limpiarPruebas()); }
    catch (e) { console.log('Aviso: no se pudieron borrar los datos de prueba:', e.message); }
  }
  process.exit(fail ? 1 : 0);
})().catch((e) => { console.error('Error ejecutando pruebas (¿servidor encendido?):', e.message); process.exit(1); });
