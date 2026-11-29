const router = require('express').Router();
const c = require('../controllers/pedido.controller');
const { verifyToken, requireRole } = require('../middlewares/auth.middleware');

router.use(verifyToken, requireRole('Cliente'));
router.get('/metodos-pago', c.metodos);
router.get('/resumen', c.resumen);
router.post('/pagar', c.pagar);
router.get('/', c.listar);
router.get('/:numero', c.obtener);
router.get('/:numero/factura', c.factura);
router.get('/:numero/factura/pdf', c.facturaPdf);
module.exports = router;
