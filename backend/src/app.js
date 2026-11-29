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
// Frontend (HTML + JS) servido desde la carpeta ../frontend del proyecto
app.use(express.static(path.join(__dirname, '..', '..', 'frontend')));
app.use(notFound);
app.use(errorHandler);

module.exports = app;
