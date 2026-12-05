// Borra los datos que deja `npm run test:api` (clientes cliente<número>@correo.com,
// categorías Cat<número> y productos Prod<número>/P<número>) y devuelve el stock que
// descontaron sus pedidos de prueba. No toca los datos reales de la tienda.
// Uso directo: node tests/limpiar-pruebas.js   (también se llama al final de api-smoke.js)
const fs = require('fs');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '..', '.env'), quiet: true });
const { pool } = require('../src/config/db');

const USU = "correo_usuario REGEXP '^cliente[0-9]{13}@correo\\\\.com$'";
const PROD = "nombre_producto REGEXP '^(Prod|P)[0-9]{13}$'";
const CAT = "nombre_categoria REGEXP '^Cat[0-9]{13}b?$'";

async function limpiarPruebas() {
  const cn = await pool.getConnection();
  try {
    await cn.beginTransaction();
    const [carritos] = await cn.query(`SELECT c.id_carrito, pe.numero_pedido FROM carrito c JOIN usuario u ON u.id_usuario = c.id_usuario
      LEFT JOIN pedido pe ON pe.id_carrito = c.id_carrito WHERE u.${USU}`);
    const ids = carritos.map((c) => c.id_carrito);
    const pagados = carritos.filter((c) => c.numero_pedido).map((c) => c.id_carrito);
    const pedidos = carritos.filter((c) => c.numero_pedido).map((c) => c.numero_pedido);
    if (pagados.length) {
      // El pago descontó estas unidades del inventario: se devuelven
      await cn.query(`UPDATE producto p JOIN (SELECT id_producto, SUM(cantidad) n FROM contiene WHERE id_carrito IN (?) GROUP BY id_producto) x
        ON x.id_producto = p.id_producto SET p.cantidad_stock = p.cantidad_stock + x.n`, [pagados]);
      await cn.query('DELETE FROM pago_simulado WHERE numero_pedido IN (?)', [pedidos]);
      await cn.query('DELETE FROM pedido WHERE numero_pedido IN (?)', [pedidos]);
    }
    if (ids.length) await cn.query('DELETE FROM carrito WHERE id_carrito IN (?)', [ids]); // contiene se borra en cascada
    const [usu] = await cn.query(`DELETE FROM usuario WHERE ${USU}`);
    const [prods] = await cn.query(`SELECT id_producto, imagen_producto FROM producto WHERE ${PROD}`);
    if (prods.length) {
      const pid = prods.map((p) => p.id_producto);
      await cn.query('DELETE FROM contiene WHERE id_producto IN (?)', [pid]);
      await cn.query('DELETE FROM producto WHERE id_producto IN (?)', [pid]);
    }
    const [cat] = await cn.query(`DELETE FROM categoria WHERE ${CAT} AND id_categoria NOT IN (SELECT id_categoria FROM producto)`);
    await cn.commit();
    prods.forEach((p) => { // imágenes subidas por la prueba (nunca las de ejemplo ni las seed-)
      const f = path.basename(p.imagen_producto || '');
      if (f && !/^https?:/i.test(p.imagen_producto) && !/^(ejemplo|seed)-/.test(f)) fs.rmSync(path.join(__dirname, '..', 'uploads', 'productos', f), { force: true });
    });
    return { pedidos: pedidos.length, usuarios: usu.affectedRows, productos: prods.length, categorias: cat.affectedRows };
  } catch (e) { await cn.rollback(); throw e; } finally { cn.release(); }
}

module.exports = { limpiarPruebas };

if (require.main === module) {
  limpiarPruebas().then((r) => { console.log('Datos de prueba borrados:', r); process.exit(0); })
    .catch((e) => { console.error('No se pudo limpiar:', e.message); process.exit(1); });
}
