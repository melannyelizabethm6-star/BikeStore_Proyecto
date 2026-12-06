const fs = require('fs');
const path = require('path');
const express = require('express');
const cors = require('cors');
const routes = require('./routes');
const { notFound, errorHandler } = require('./middlewares/error.middleware');

const app = express();
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use('/uploads', express.static(path.join(__dirname, '..', 'uploads')));
app.use('/api', routes);
// Frontend (React) ya compilado: carpeta ../frontend/dist (se genera con "npm run build" dentro de frontend)
const DIST = path.join(__dirname, '..', '..', 'frontend', 'dist');
app.use(express.static(DIST));
app.get('/', (req, res, next) => {
  if (fs.existsSync(path.join(DIST, 'index.html'))) return next();
  res.status(503).type('text').send('Falta compilar el frontend: entre a la carpeta frontend y ejecute "npm install" y "npm run build".');
});
app.use(notFound);
app.use(errorHandler);

module.exports = app;
