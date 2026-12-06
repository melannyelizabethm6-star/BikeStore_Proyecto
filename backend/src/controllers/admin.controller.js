const producto = require('../services/producto.service');
const categoria = require('../services/categoria.service');
const usuario = require('../services/usuario.service');
const informe = require('../services/informe.service');
const { borrarImagen } = require('../middlewares/upload.middleware');
const wrap = (fn) => async (req, res, next) => { try { await fn(req, res); } catch (e) { next(e); } };
const AppError = require('../utils/AppError');
// Id de la URL: si no es un entero positivo (por ejemplo /admin/productos/abc) el registro no existe
const NO_EXISTE = { productos: 'El producto no existe', categorias: 'La categoría no existe', usuarios: 'El usuario no existe' };
const id = (req) => {
  const n = Number(req.params.id);
  if (!/^\d+$/.test(req.params.id) || n <= 0) throw new AppError(NO_EXISTE[req.path.split('/')[1]] || 'El registro no existe', 404);
  return n;
};

module.exports = {
  // Productos
  prodListar: wrap(async (req, res) => { const p = await producto.listar(req.query); res.json({ ok: true, total: p.length, productos: p }); }),
  prodObtener: wrap(async (req, res) => { const { productoPublico } = require('../utils/format'); res.json({ ok: true, producto: productoPublico(await producto.obtener(id(req))) }); }),
  prodCrear: async (req, res, next) => {
    try { res.status(201).json({ ok: true, message: 'Producto registrado correctamente', producto: await producto.crear(req.body, req.file) }); }
    catch (e) { if (req.file) borrarImagen(req.file.filename); next(e); }
  },
  prodActualizar: async (req, res, next) => {
    try {
      const r = await producto.actualizar(id(req), req.body, req.file);
      if (r.imagenAnterior) await borrarImagen(r.imagenAnterior);
      res.json({ ok: true, message: 'Producto actualizado correctamente', producto: r.producto });
    } catch (e) { if (req.file) borrarImagen(req.file.filename); next(e); }
  },
  prodInactivar: wrap(async (req, res) => res.json({ ok: true, message: 'Producto inactivado. Ya no aparece en el catálogo', producto: await producto.inactivar(id(req)) })),
  prodActivar: wrap(async (req, res) => res.json({ ok: true, message: 'Producto reactivado', producto: await producto.activar(id(req)) })),
  // Categorías
  catListar: wrap(async (req, res) => res.json({ ok: true, categorias: await categoria.listar() })),
  catCrear: wrap(async (req, res) => res.status(201).json({ ok: true, message: 'Categoría registrada', categoria: await categoria.crear(req.body) })),
  catActualizar: wrap(async (req, res) => res.json({ ok: true, message: 'Categoría actualizada', categoria: await categoria.actualizar(id(req), req.body) })),
  catInactivar: wrap(async (req, res) => res.json({ ok: true, message: 'Categoría inactivada', categoria: await categoria.inactivar(id(req)) })),
  catActivar: wrap(async (req, res) => res.json({ ok: true, message: 'Categoría activada', categoria: await categoria.activar(id(req)) })),
  // Usuarios
  usrListar: wrap(async (req, res) => { const u = await usuario.listar(req.query); res.json({ ok: true, total: u.length, usuarios: u, mensaje: u.length ? undefined : 'No se encontraron usuarios' }); }),
  usrObtener: wrap(async (req, res) => res.json({ ok: true, usuario: await usuario.obtener(id(req)) })),
  usrRol: wrap(async (req, res) => res.json({ ok: true, message: 'Rol actualizado correctamente', usuario: await usuario.cambiarRol(id(req), req.body, req.user.id_usuario) })),
  usrEstado: wrap(async (req, res) => res.json({ ok: true, message: 'Estado de la cuenta actualizado', usuario: await usuario.cambiarEstado(id(req), req.body, req.user.id_usuario) })),
  // Tablero e informes
  tablero: wrap(async (req, res) => res.json({ ok: true, tablero: await informe.tablero(req.query) })),
  alertas: wrap(async (req, res) => res.json({ ok: true, ...(await informe.alertas()) })),
  ventas: wrap(async (req, res) => res.json({ ok: true, informe: await informe.ventas(req.query) })),
  masVendidos: wrap(async (req, res) => res.json({ ok: true, informe: await informe.productosMasVendidos(req.query) })),
  pedidos: wrap(async (req, res) => res.json({ ok: true, informe: await informe.pedidos(req.query) })),
  exportar: wrap(async (req, res) => {
    const r = await informe.exportar(req.query.tipo, req.query.formato, req.query);
    res.set({ 'Content-Type': r.mime, 'Content-Disposition': `attachment; filename="${r.nombre}"` }).send(r.buffer);
  })
};
