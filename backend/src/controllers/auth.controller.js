const svc = require('../services/auth.service');
const wrap = (fn) => async (req, res, next) => { try { await fn(req, res); } catch (e) { next(e); } };

module.exports = {
  preguntas: wrap(async (req, res) => res.json({ ok: true, preguntas: await svc.listarPreguntas() })),
  registro: wrap(async (req, res) => res.status(201).json({ ok: true, message: 'Registro exitoso. Ya puede iniciar sesión', usuario: await svc.registrar(req.body) })),
  login: wrap(async (req, res) => res.json({ ok: true, message: 'Inicio de sesión exitoso', ...(await svc.login(req.body)) })),
  perfil: wrap(async (req, res) => res.json({ ok: true, usuario: await svc.perfil(req.user.id_usuario) })),
  recuperarPregunta: wrap(async (req, res) => res.json({ ok: true, ...(await svc.obtenerPregunta(req.body)) })),
  recuperarVerificar: wrap(async (req, res) => res.json({ ok: true, message: 'Respuesta correcta. Ya puede definir su nueva contraseña', ...(await svc.verificarRespuesta(req.body)) })),
  recuperarRestablecer: wrap(async (req, res) => { await svc.restablecerPassword(req.body); res.json({ ok: true, message: 'Contraseña actualizada correctamente. Ya puede iniciar sesión' }); })
};
