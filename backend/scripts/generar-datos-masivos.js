/* Genera ../sql/datos_masivos.sql con:
   - 900 productos (600 bicicletas, 120 repuestos, 90 cascos, 90 accesorios) con fotos reales
     de uploads/productos/seed-*.jpg (bajar antes con: node scripts/descargar-imagenes.js)
   - 100 clientes (90 Activos, 10 Inactivos). El único administrador sigue siendo el del .env.
   - Un carrito activo por cliente con 1 a 10 productos (precio_unitario y total_carrito correctos).
   Datos de acceso de los clientes de prueba: cliente001@bikestore.test … cliente100@bikestore.test,
   contraseña Cliente123*, respuesta de seguridad "bikestore".
   Uso:  node scripts/generar-datos-masivos.js            → solo escribe el .sql
         node scripts/generar-datos-masivos.js --cargar   → además lo ejecuta en la BD del .env
   El .sql es repetible: primero borra lo sembrado antes (correos @bikestore.test e imágenes seed-*),
   sin tocar pedidos, el administrador ni los productos creados a mano. */
const fs = require('fs');
const path = require('path');
const bcrypt = require('bcrypt');

const PASSWORD = 'Cliente123*';
const RESPUESTA = 'bikestore';
const DOMINIO = '@bikestore.test';

// PRNG con semilla: siempre genera los mismos datos
let semilla = 20261128;
const rnd = () => ((semilla = (semilla * 1664525 + 1013904223) % 4294967296) / 4294967296);
const ent = (a, b) => a + Math.floor(rnd() * (b - a + 1));
const uno = (arr) => arr[Math.floor(rnd() * arr.length)];
const redondeo = (n, paso) => Math.round(n / paso) * paso;
const q = (s) => `'${String(s).replace(/\\/g, '\\\\').replace(/'/g, "''")}'`;

const imgPath = path.join(__dirname, 'seed', 'imagenes-ok.json');
if (!fs.existsSync(imgPath)) {
  console.error('Falta scripts/seed/imagenes-ok.json. Ejecute primero: node scripts/descargar-imagenes.js');
  process.exit(1);
}
const IMG = require(imgPath);

/* ---------- Productos ---------- */
const MARCAS = ['Cóndor', 'Andina', 'Volcán', 'Pacífico', 'Sierra Nevada', 'Cumbre', 'Ráfaga', 'Orinoco',
  'Tayrona', 'Nevado', 'Halcón', 'Quimbaya', 'Magdalena', 'Puma', 'Colibrí'];
const TIPOS_BICI = [
  { tipo: 'MTB', desc: 'Bicicleta de montaña', rodadas: ['27.5', '29'], precio: [1200000, 9500000], extra: ['suspensión delantera', 'doble suspensión', 'frenos de disco hidráulicos', 'transmisión 1x12'] },
  { tipo: 'Ruta', desc: 'Bicicleta de ruta', rodadas: ['700c'], precio: [2500000, 15000000], extra: ['cuadro de carbono', 'grupo de 22 velocidades', 'ruedas aerodinámicas', 'frenos de disco'] },
  { tipo: 'Urbana', desc: 'Bicicleta urbana', rodadas: ['26', '28', '700c'], precio: [700000, 2500000], extra: ['parrilla trasera', 'guardabarros', 'cambios internos', 'sillín confort'] },
  { tipo: 'BMX', desc: 'Bicicleta BMX', rodadas: ['20'], precio: [600000, 2200000], extra: ['cuadro de cromoly', 'rotor 360°', 'pegs incluidos', 'freno U-brake'] },
  { tipo: 'Eléctrica', desc: 'Bicicleta eléctrica', rodadas: ['26', '27.5', '28'], precio: [3500000, 14000000], extra: ['batería de 500 Wh', 'motor central de 250 W', 'autonomía de 80 km', 'pantalla LCD'] },
  { tipo: 'Gravel', desc: 'Bicicleta gravel', rodadas: ['700c', '650b'], precio: [2800000, 11000000], extra: ['llantas tubeless', 'manubrio drop', 'anclajes para bikepacking', 'frenos de disco'] },
  { tipo: 'Plegable', desc: 'Bicicleta plegable', rodadas: ['16', '20'], precio: [900000, 4000000], extra: ['plegado en 10 segundos', 'cuadro de aluminio', '7 velocidades', 'bolsa de transporte'] },
  { tipo: 'Infantil', desc: 'Bicicleta infantil', rodadas: ['12', '16', '20', '24'], precio: [350000, 1200000], extra: ['ruedas de entrenamiento', 'frenos V-brake', 'cuadro liviano', 'cadena protegida'] },
  { tipo: 'Fixie', desc: 'Bicicleta de piñón fijo', rodadas: ['700c'], precio: [800000, 2600000], extra: ['piñón fijo/libre', 'rines de perfil alto', 'cuadro de acero', 'manubrio bullhorn'] },
  { tipo: 'Touring', desc: 'Bicicleta de cicloturismo', rodadas: ['26', '700c'], precio: [2200000, 7000000], extra: ['portaequipajes delantero y trasero', 'cuadro de acero', '27 velocidades', 'dínamo en buje'] }
];
const LINEAS = ['Trail', 'Sport', 'Pro', 'Elite', 'Comp', 'Expert', 'Race', 'Explorer', 'Classic', 'Neo', 'Max', 'Lite'];
const COLORES = ['Negro', 'Rojo', 'Azul', 'Verde', 'Blanco', 'Gris', 'Naranja', 'Amarillo'];

const REPUESTOS = [
  ['Llanta', 'Llanta para bicicleta', [45000, 280000], ['rodada 26', 'rodada 27.5', 'rodada 29', '700x25c', '700x32c']],
  ['Neumático tubeless', 'Neumático sin cámara', [120000, 380000], ['29x2.25', '27.5x2.4', '700x28c']],
  ['Cámara', 'Cámara de aire', [15000, 45000], ['válvula presta', 'válvula schrader']],
  ['Cadena', 'Cadena de transmisión', [40000, 260000], ['8 velocidades', '11 velocidades', '12 velocidades']],
  ['Cassette', 'Piñonera trasera', [120000, 950000], ['11-42T', '10-51T', '11-28T']],
  ['Pastillas de freno', 'Juego de pastillas para freno de disco', [30000, 120000], ['orgánicas', 'metálicas']],
  ['Disco de freno', 'Rotor de freno', [60000, 240000], ['160 mm', '180 mm', '203 mm']],
  ['Pedales', 'Par de pedales', [45000, 480000], ['de plataforma', 'automáticos SPD']],
  ['Sillín', 'Sillín ergonómico', [70000, 450000], ['de gel', 'de carbono', 'de ruta']],
  ['Manubrio', 'Manubrio de aluminio', [60000, 520000], ['plano 760 mm', 'drop 420 mm', 'riser 780 mm']],
  ['Desviador trasero', 'Descarrilador trasero', [150000, 1200000], ['11 velocidades', '12 velocidades']],
  ['Plato', 'Plato delantero', [90000, 600000], ['32T', '34T', '36T']],
  ['Rin', 'Rin de doble pared', [110000, 900000], ['29 pulgadas', '27.5 pulgadas', '700c']],
  ['Tija de sillín', 'Tija de sillín', [50000, 950000], ['31.6 mm', 'telescópica 150 mm']]
];
const CASCOS = [
  ['Casco MTB', 'Casco para montaña con visera', [150000, 650000]],
  ['Casco de ruta', 'Casco aerodinámico para ruta', [180000, 900000]],
  ['Casco urbano', 'Casco urbano con luz trasera', [120000, 380000]],
  ['Casco integral', 'Casco integral para enduro y descenso', [450000, 1500000]],
  ['Casco infantil', 'Casco para niños con ajuste rápido', [70000, 180000]]
];
const ACCESORIOS = [
  ['Luz LED delantera', 'Luz recargable USB', [35000, 260000]],
  ['Luz trasera', 'Luz trasera intermitente', [25000, 120000]],
  ['Candado en U', 'Candado de acero reforzado', [55000, 280000]],
  ['Guantes', 'Guantes de ciclismo acolchados', [40000, 160000]],
  ['Caramañola', 'Botella para hidratación', [15000, 70000]],
  ['Portacaramañola', 'Soporte para botella', [20000, 110000]],
  ['Bomba de aire', 'Bomba de aire portátil', [45000, 220000]],
  ['Ciclocomputador', 'Ciclocomputador GPS', [250000, 1800000]],
  ['Gafas de ciclismo', 'Gafas con protección UV', [60000, 420000]],
  ['Maleta de sillín', 'Bolso para herramientas bajo el sillín', [35000, 150000]],
  ['Multiherramienta', 'Kit de herramientas plegable', [40000, 190000]],
  ['Jersey', 'Camiseta técnica de ciclismo', [90000, 320000]]
];

const nombres = new Set();
function nombreUnico(base) {
  let n = base.slice(0, 100);
  for (let i = 2; nombres.has(n); i++) n = `${base} v${i}`.slice(0, 100);
  nombres.add(n);
  return n;
}
function stock() {
  const r = rnd();
  if (r < 0.06) return 0;              // agotado
  if (r < 0.2) return ent(1, 5);       // existencias bajas (umbral 5)
  return ent(6, 60);
}
const productos = [];
function agregar(cat, nombre, desc, rango, imgs, i) {
  productos.push({
    cat, nombre: nombreUnico(nombre), desc: desc.slice(0, 500),
    precio: redondeo(ent(rango[0], rango[1]), 1000), stock: stock(),
    img: imgs[i % imgs.length], estado: rnd() < 0.03 ? 'Inactivo' : 'Activo'
  });
}

for (let i = 0; i < 600; i++) {
  const t = TIPOS_BICI[i % TIPOS_BICI.length];
  const marca = uno(MARCAS), linea = uno(LINEAS), rodada = uno(t.rodadas), color = uno(COLORES);
  const modelo = `${String.fromCharCode(65 + ent(0, 25))}${ent(100, 999)}`;
  const nombre = `${t.tipo} ${marca} ${linea} ${modelo} R${rodada}`;
  const desc = `${t.desc} ${marca} línea ${linea}, rodada ${rodada}, color ${color.toLowerCase()}, con ${uno(t.extra)} y ${uno(t.extra)}.`;
  agregar('Bicicletas', nombre, desc, t.precio, IMG.bicicletas, i);
}
for (let i = 0; i < 120; i++) {
  const [tipo, desc, rango, vars] = REPUESTOS[i % REPUESTOS.length];
  const marca = uno(MARCAS), v = uno(vars);
  agregar('Repuestos', `${tipo} ${marca} ${v} ${ent(10, 99)}`, `${desc} ${marca}, ${v}. Compatible con la mayoría de bicicletas.`, rango, IMG.repuestos, i);
}
for (let i = 0; i < 90; i++) {
  const [tipo, desc, rango] = CASCOS[i % CASCOS.length];
  const marca = uno(MARCAS), talla = uno(['S', 'M', 'L', 'XL']), color = uno(COLORES);
  agregar('Cascos', `${tipo} ${marca} ${color} talla ${talla} ${ent(10, 99)}`, `${desc}, marca ${marca}, talla ${talla}, color ${color.toLowerCase()}. Certificado de seguridad.`, rango, IMG.cascos, i);
}
for (let i = 0; i < 90; i++) {
  const [tipo, desc, rango] = ACCESORIOS[i % ACCESORIOS.length];
  const marca = uno(MARCAS);
  agregar('Accesorios', `${tipo} ${marca} ${uno(LINEAS)} ${ent(10, 99)}`, `${desc} de la marca ${marca}.`, rango, IMG.accesorios, i);
}

/* ---------- Clientes y carritos ---------- */
const NOMBRES = ['Ana', 'Luis', 'Camila', 'Andrés', 'Valentina', 'Santiago', 'Mariana', 'Juan', 'Daniela', 'Carlos',
  'Sofía', 'Felipe', 'Laura', 'Mateo', 'Isabella', 'Sebastián', 'Paula', 'Diego', 'Natalia', 'Julián',
  'Gabriela', 'David', 'Manuela', 'Alejandro', 'Sara', 'Miguel', 'Juliana', 'Esteban', 'Carolina', 'Nicolás'];
const APELLIDOS = ['Gómez', 'Rodríguez', 'Martínez', 'López', 'García', 'Hernández', 'Ramírez', 'Torres', 'Castro',
  'Vargas', 'Rojas', 'Moreno', 'Jiménez', 'Muñoz', 'Ortiz', 'Caicedo', 'Restrepo', 'Ospina', 'Cárdenas', 'Valencia'];

const vendibles = productos.filter((p) => p.estado === 'Activo' && p.stock > 0);
const clientes = [];
for (let i = 1; i <= 100; i++) {
  const n = `${uno(NOMBRES)} ${uno(APELLIDOS)} ${uno(APELLIDOS)}`;
  const items = new Map();
  const cuantos = ent(1, 10);
  while (items.size < cuantos) {
    const p = uno(vendibles);
    if (!items.has(p.nombre)) items.set(p.nombre, { p, cantidad: ent(1, Math.min(3, p.stock)) });
  }
  clientes.push({
    nombre: n, correo: `cliente${String(i).padStart(3, '0')}${DOMINIO}`, pregunta: ent(0, 4),
    estado: i % 10 === 0 ? 'Inactivo' : 'Activo', items: [...items.values()]
  });
}

/* ---------- SQL ---------- */
(async () => {
  const rounds = Number(process.env.BCRYPT_ROUNDS) || 10;
  const hashPass = await bcrypt.hash(PASSWORD, rounds);
  const hashResp = await bcrypt.hash(RESPUESTA.trim().toLowerCase(), rounds);

  const L = [];
  L.push('-- Bike Store: datos masivos de prueba (generado por backend/scripts/generar-datos-masivos.js)');
  L.push(`-- ${productos.length} productos, ${clientes.length} clientes, ${clientes.length} carritos activos.`);
  L.push(`-- Clientes: cliente001${DOMINIO} … cliente100${DOMINIO} / contraseña ${PASSWORD} / respuesta ${RESPUESTA}`);
  L.push('-- Requiere: sql/bikestore.sql (y las imágenes uploads/productos/seed-*.jpg).');
  // SQL_SAFE_UPDATES: MySQL Workbench lo trae activo y bloquea los DELETE de limpieza (error 1175)
  L.push('SET NAMES utf8mb4;', 'USE bikestore;', 'SET @bs_safe_updates := @@SQL_SAFE_UPDATES;', 'SET SQL_SAFE_UPDATES = 0;', 'START TRANSACTION;', '');
  L.push('-- 1) Limpia lo sembrado antes (no toca pedidos, administrador ni productos creados a mano)');
  L.push(`DELETE ct FROM contiene ct JOIN carrito c ON c.id_carrito = ct.id_carrito JOIN usuario u ON u.id_usuario = c.id_usuario
  WHERE u.correo_usuario LIKE '%${DOMINIO}' AND NOT EXISTS (SELECT 1 FROM pedido pe WHERE pe.id_carrito = c.id_carrito);`);
  L.push(`DELETE c FROM carrito c JOIN usuario u ON u.id_usuario = c.id_usuario
  WHERE u.correo_usuario LIKE '%${DOMINIO}' AND NOT EXISTS (SELECT 1 FROM pedido pe WHERE pe.id_carrito = c.id_carrito);`);
  L.push(`DELETE u FROM usuario u WHERE u.correo_usuario LIKE '%${DOMINIO}' AND u.rol_usuario = 'Cliente'
  AND NOT EXISTS (SELECT 1 FROM carrito c WHERE c.id_usuario = u.id_usuario);`);
  L.push(`DELETE p FROM producto p WHERE p.imagen_producto LIKE 'uploads/productos/seed-%'
  AND NOT EXISTS (SELECT 1 FROM contiene ct WHERE ct.id_producto = p.id_producto);`, '');

  L.push('-- 2) Categorías (si no existen)');
  L.push("INSERT IGNORE INTO categoria (nombre_categoria) VALUES ('Bicicletas'), ('Cascos'), ('Accesorios'), ('Repuestos');");
  for (const c of ['Bicicletas', 'Cascos', 'Accesorios', 'Repuestos']) {
    L.push(`SET @cat_${c} := (SELECT id_categoria FROM categoria WHERE nombre_categoria = ${q(c)});`);
  }
  L.push('');

  L.push('-- 3) Productos');
  for (let i = 0; i < productos.length; i += 100) {
    const filas = productos.slice(i, i + 100).map((p) =>
      ` (@cat_${p.cat}, ${q(p.nombre)}, ${q(p.desc)}, ${p.precio.toFixed(2)}, ${p.stock}, ${q(p.img)}, ${q(p.estado)})`);
    L.push('INSERT INTO producto (id_categoria, nombre_producto, descripcion_producto, precio_producto, cantidad_stock, imagen_producto, estado_producto) VALUES');
    // Si un producto de una carga anterior no se pudo borrar (está en el carrito de otro usuario), se conserva
    L.push(filas.join(',\n') + '\nON DUPLICATE KEY UPDATE nombre_producto = nombre_producto;');
  }
  L.push('');

  L.push('-- 4) Clientes');
  for (let k = 0; k < 5; k++) {
    L.push(`SET @preg_${k} := (SELECT id_pregunta FROM pregunta_seguridad ORDER BY id_pregunta LIMIT 1 OFFSET ${k});`);
  }
  L.push('SET @preg_1 := COALESCE(@preg_1, @preg_0), @preg_2 := COALESCE(@preg_2, @preg_0), @preg_3 := COALESCE(@preg_3, @preg_0), @preg_4 := COALESCE(@preg_4, @preg_0);');
  L.push('INSERT INTO usuario (id_pregunta, nombre_usuario, correo_usuario, password_usuario, respuesta_usuario, estado_usuario, rol_usuario) VALUES');
  L.push(clientes.map((c) => ` (@preg_${c.pregunta}, ${q(c.nombre)}, ${q(c.correo)}, ${q(hashPass)}, ${q(hashResp)}, ${q(c.estado)}, 'Cliente')`).join(',\n') + '\nON DUPLICATE KEY UPDATE correo_usuario = correo_usuario;', ''); // cliente con pedidos de una carga anterior: se conserva

  L.push('-- 5) Carritos activos (sin pedido) con 1 a 10 productos');
  for (const c of clientes) {
    L.push(`INSERT INTO carrito (id_usuario) SELECT id_usuario FROM usuario WHERE correo_usuario = ${q(c.correo)};`);
    L.push('SET @c := LAST_INSERT_ID();');
    L.push('INSERT INTO contiene (id_carrito, id_producto, cantidad, precio_unitario) SELECT @c, p.id_producto, v.cant, p.precio_producto FROM producto p JOIN (');
    L.push(c.items.map((it, j) => `  ${j ? 'UNION ALL ' : ''}SELECT ${q(it.p.nombre)} AS nom, ${it.cantidad} AS cant`).join('\n'));
    L.push(') v ON v.nom = p.nombre_producto;');
    L.push('UPDATE carrito SET total_carrito = (SELECT COALESCE(SUM(cantidad * precio_unitario), 0) FROM contiene WHERE id_carrito = @c) WHERE id_carrito = @c;');
  }
  L.push('', 'COMMIT;', 'SET SQL_SAFE_UPDATES = @bs_safe_updates;', '');

  const salida = path.join(__dirname, '..', '..', 'sql', 'datos_masivos.sql');
  fs.writeFileSync(salida, L.join('\n'), 'utf8');
  // Archivo único: esquema + datos de prueba + datos masivos (crea la BD ya poblada)
  const sqlDir = path.dirname(salida);
  const leer = (f) => fs.readFileSync(path.join(sqlDir, f), 'utf8').replace(/^﻿/, '');
  fs.writeFileSync(path.join(sqlDir, 'bikestore_completo.sql'), [
    '-- =====================================================================',
    '-- BIKE STORE - Base de datos COMPLETA y poblada (un solo archivo)',
    '-- = bikestore.sql + datos_prueba.sql + datos_masivos.sql (lo genera scripts/generar-datos-masivos.js; no editar a mano)',
    '-- ATENCIÓN: borra y vuelve a crear la base de datos bikestore.',
    '-- Workbench: abrir y ejecutar todo con el rayo. Consola: mysql -u root -p --default-character-set=utf8mb4 < sql/bikestore_completo.sql',
    '-- =====================================================================',
    leer('bikestore.sql'), '', leer('datos_prueba.sql'), '', L.join('\n'), ''].join('\n'), 'utf8');
  const lineas = clientes.reduce((s, c) => s + c.items.length, 0);
  console.log(`Escrito ${path.relative(process.cwd(), salida)}: ${productos.length} productos, ${clientes.length} clientes, ${lineas} líneas de carrito.`);

  if (process.argv.includes('--cargar')) {
    const mysql = require('mysql2/promise');
    const env = require('../src/config/env');
    const conn = await mysql.createConnection({ ...env.db, multipleStatements: true, charset: 'utf8mb4' });
    try {
      await conn.query(L.join('\n').replace(/^USE bikestore;$/m, `USE \`${env.db.database}\`;`));
      const [[r]] = await conn.query(`SELECT
        (SELECT COUNT(*) FROM producto) productos,
        (SELECT COUNT(*) FROM usuario WHERE rol_usuario='Cliente') clientes,
        (SELECT COUNT(*) FROM usuario WHERE rol_usuario='Administrador') admins,
        (SELECT COUNT(*) FROM carrito c WHERE NOT EXISTS (SELECT 1 FROM pedido p WHERE p.id_carrito=c.id_carrito)) carritos_activos`);
      console.log('Cargado en MySQL:', r);
    } catch (e) {
      await conn.query('ROLLBACK').catch(() => {});
      console.error('Error al cargar:', e.message);
      process.exitCode = 1;
    } finally { await conn.end(); }
  }
})();
