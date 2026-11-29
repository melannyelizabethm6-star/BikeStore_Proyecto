const router = require('express').Router();
const c = require('../controllers/carrito.controller');
const { verifyToken, requireRole } = require('../middlewares/auth.middleware');

router.use(verifyToken, requireRole('Cliente'));
router.get('/', c.ver);
router.post('/items', c.agregar);
router.put('/items/:id_producto', c.modificar);
router.delete('/items/:id_producto', c.eliminar);
module.exports = router;
