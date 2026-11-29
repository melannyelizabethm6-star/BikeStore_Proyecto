const router = require('express').Router();
const c = require('../controllers/auth.controller');
const { verifyToken } = require('../middlewares/auth.middleware');

router.get('/preguntas', c.preguntas);                         // lista de preguntas personales (HU 01)
router.post('/registro', c.registro);                          // HU 01
router.post('/login', c.login);                                // HU 02
router.get('/perfil', verifyToken, c.perfil);                  // datos del usuario logueado
router.post('/recuperar/pregunta', c.recuperarPregunta);       // HU 03 paso 1
router.post('/recuperar/verificar', c.recuperarVerificar);     // HU 03 paso 2
router.post('/recuperar/restablecer', c.recuperarRestablecer); // HU 03 paso 3
module.exports = router;
