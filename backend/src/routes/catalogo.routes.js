const router = require('express').Router();
const c = require('../controllers/catalogo.controller');

// Públicas (no requieren sesión)
router.get('/', c.listar);               // ?categoria=1&buscar=casco&orden=precio_asc|precio_desc
router.get('/categorias', c.categorias);
router.get('/:id', c.detalle);
module.exports = router;
