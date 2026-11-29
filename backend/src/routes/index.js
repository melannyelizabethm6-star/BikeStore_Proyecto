const router = require('express').Router();

router.get('/health', (req, res) => res.json({ ok: true, message: 'Bike Store API funcional' }));
router.use('/auth', require('./auth.routes'));
router.use('/catalogo', require('./catalogo.routes'));
router.use('/carrito', require('./carrito.routes'));
router.use('/pedidos', require('./pedido.routes'));
router.use('/admin', require('./admin.routes'));
module.exports = router;
