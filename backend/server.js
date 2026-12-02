const os = require('os');
const app = require('./src/app');
const env = require('./src/config/env');
const { pool } = require('./src/config/db');
const seedAdmin = require('./src/startup/seedAdmin');

async function main() {
  try {
    await pool.query('SELECT 1');
  } catch (error) {
    console.error('\n[ERROR] No se pudo conectar a MySQL:', error.message);
    console.error('Revise DB_HOST, DB_USER, DB_PASSWORD y DB_NAME en el archivo .env');
    console.error('y que haya ejecutado sql/bikestore_completo.sql (ver README).\n');
    process.exit(1);
  }
  try {
    await seedAdmin();
  } catch (error) {
    console.error('\n[ERROR] No se pudo crear el administrador inicial:', error.message);
    console.error('¿Ejecutó sql/bikestore_completo.sql para crear las tablas?\n');
    process.exit(1);
  }
  app.listen(env.port, () => {
    console.log(`Bike Store API lista en http://localhost:${env.port}`);
    console.log(`Prueba rápida: http://localhost:${env.port}/api/health`);
    // Direcciones para abrir la tienda desde otro dispositivo conectado a la misma red
    // (se omiten adaptadores virtuales como WSL, VirtualBox o VMware)
    const ips = Object.entries(os.networkInterfaces())
      .filter(([nombre]) => !/vethernet|wsl|virtualbox|vmware|hyper-v/i.test(nombre))
      .flatMap(([, lista]) => lista)
      .filter((i) => i.family === 'IPv4' && !i.internal).map((i) => i.address);
    ips.forEach((ip) => console.log(`En la red local: http://${ip}:${env.port}`));
  });
}
main();
