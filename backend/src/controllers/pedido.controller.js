const svc = require('../services/pedido.service');
const wrap = (fn) => async (req, res, next) => { try { await fn(req, res); } catch (e) { next(e); } };
const uid = (req) => req.user.id_usuario;

module.exports = {
  metodos: wrap(async (req, res) => res.json({ ok: true, metodos_pago: await svc.metodosActivos() })),
  resumen: wrap(async (req, res) => res.json({ ok: true, resumen: await svc.resumen(uid(req)) })),
  pagar: wrap(async (req, res) => res.status(201).json({ ok: true, pedido: await svc.pagar(uid(req), req.body) })),
  listar: wrap(async (req, res) => res.json({ ok: true, pedidos: await svc.listar(uid(req)) })),
  obtener: wrap(async (req, res) => res.json({ ok: true, pedido: await svc.obtener(uid(req), Number(req.params.numero)) })),
  factura: wrap(async (req, res) => res.json({ ok: true, factura: await svc.factura(uid(req), Number(req.params.numero)) })),
  facturaPdf: wrap(async (req, res) => {
    const buf = await svc.facturaPdf(uid(req), Number(req.params.numero));
    res.set({ 'Content-Type': 'application/pdf', 'Content-Disposition': `inline; filename="factura-${req.params.numero}.pdf"` }).send(buf);
  })
};
