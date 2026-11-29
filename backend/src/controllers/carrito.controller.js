const svc = require('../services/carrito.service');
const wrap = (fn) => async (req, res, next) => { try { await fn(req, res); } catch (e) { next(e); } };
const uid = (req) => req.user.id_usuario;

module.exports = {
  ver: wrap(async (req, res) => res.json({ ok: true, carrito: await svc.ver(uid(req)) })),
  agregar: wrap(async (req, res) => res.status(201).json({ ok: true, message: 'Producto agregado al carrito', carrito: await svc.agregar(uid(req), req.body) })),
  modificar: wrap(async (req, res) => res.json({ ok: true, message: 'Cantidad actualizada', carrito: await svc.modificar(uid(req), req.params.id_producto, req.body) })),
  eliminar: wrap(async (req, res) => res.json({ ok: true, message: 'Producto eliminado del carrito', carrito: await svc.eliminar(uid(req), req.params.id_producto) }))
};
