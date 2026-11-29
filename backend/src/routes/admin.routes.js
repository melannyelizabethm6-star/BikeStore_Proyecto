const router = require('express').Router();
const c = require('../controllers/admin.controller');
const { verifyToken, requireRole } = require('../middlewares/auth.middleware');
const { subirImagenProducto } = require('../middlewares/upload.middleware');

router.use(verifyToken, requireRole('Administrador'));

// Productos (imagen: form-data, campo "imagen_producto")
router.get('/productos', c.prodListar);
router.get('/productos/:id', c.prodObtener);
router.post('/productos', subirImagenProducto, c.prodCrear);
router.put('/productos/:id', subirImagenProducto, c.prodActualizar);
router.patch('/productos/:id/inactivar', c.prodInactivar);
router.patch('/productos/:id/activar', c.prodActivar);

// Categorías
router.get('/categorias', c.catListar);
router.post('/categorias', c.catCrear);
router.put('/categorias/:id', c.catActualizar);
router.patch('/categorias/:id/inactivar', c.catInactivar);
router.patch('/categorias/:id/activar', c.catActivar);

// Usuarios
router.get('/usuarios', c.usrListar);
router.get('/usuarios/:id', c.usrObtener);
router.patch('/usuarios/:id/rol', c.usrRol);
router.patch('/usuarios/:id/estado', c.usrEstado);

// Tablero, alertas e informes (?fecha_inicio=AAAA-MM-DD&fecha_fin=AAAA-MM-DD&id_categoria=1)
router.get('/tablero', c.tablero);
router.get('/alertas', c.alertas);
router.get('/informes/ventas', c.ventas);
router.get('/informes/productos-mas-vendidos', c.masVendidos);
router.get('/informes/pedidos', c.pedidos);
router.get('/informes/exportar', c.exportar); // ?tipo=ventas|productos-mas-vendidos|pedidos&formato=excel|pdf
module.exports = router;
