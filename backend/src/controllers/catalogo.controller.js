const svc = require('../services/catalogo.service');
const wrap = (fn) => async (req, res, next) => { try { await fn(req, res); } catch (e) { next(e); } };

module.exports = {
  listar: wrap(async (req, res) => {
    const productos = await svc.listar(req.query);
    res.json({ ok: true, total: productos.length, productos, mensaje: productos.length ? undefined : 'No hay productos disponibles con esos criterios' });
  }),
  categorias: wrap(async (req, res) => res.json({ ok: true, categorias: await svc.categoriasActivas() })),
  detalle: wrap(async (req, res) => res.json({ ok: true, producto: await svc.detalle(Number(req.params.id)) }))
};
