const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '..', '..', '.env'), quiet: true });

const num = (v, d) => (v !== undefined && v !== '' && !Number.isNaN(Number(v)) ? Number(v) : d);

module.exports = {
  port: num(process.env.PORT, 3000),
  db: {
    host: process.env.DB_HOST || 'localhost',
    port: num(process.env.DB_PORT, 3306),
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_NAME || 'bikestore'
  },
  jwtSecret: process.env.JWT_SECRET || 'cambia_este_secreto_bikestore',
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '8h',
  bcryptRounds: num(process.env.BCRYPT_ROUNDS, 10),
  admin: {
    nombre: process.env.ADMIN_NOMBRE || 'Administrador Bike Store',
    email: process.env.ADMIN_EMAIL || 'admin@bikestore.com',
    password: process.env.ADMIN_PASSWORD || 'Admin123*',
    respuesta: process.env.ADMIN_RESPUESTA || 'bikestore'
  },
  stockBajoUmbral: num(process.env.STOCK_BAJO_UMBRAL, 5),
  maxImageMb: num(process.env.MAX_IMAGE_MB, 5)
};
