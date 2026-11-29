const AppError = require('../utils/AppError');
const { verificar } = require('../utils/jwt');
const { query } = require('../config/db');

async function verifyToken(req, res, next) {
  try {
    const header = req.headers.authorization || '';
    const [tipo, token] = header.split(' ');
    if (tipo !== 'Bearer' || !token) throw new AppError('Debe iniciar sesión (falta el token Bearer)', 401);

    let payload;
    try { payload = verificar(token); } catch { throw new AppError('Token inválido o vencido', 401); }
    if (payload.proposito !== 'acceso') throw new AppError('Token inválido para esta operación', 401);

    const [u] = await query(
      'SELECT id_usuario, nombre_usuario, correo_usuario, rol_usuario, estado_usuario FROM usuario WHERE id_usuario = ?',
      [payload.id_usuario]
    );
    if (!u) throw new AppError('El usuario del token ya no existe', 401);
    if (u.estado_usuario !== 'Activo') {
      throw new AppError('Su cuenta se encuentra inactiva. Comuníquese con el administrador', 403);
    }
    req.user = u;
    next();
  } catch (e) { next(e); }
}

const requireRole = (...roles) => (req, res, next) => {
  if (!req.user || !roles.includes(req.user.rol_usuario)) {
    return next(new AppError('No tiene permisos para realizar esta acción', 403));
  }
  next();
};

module.exports = { verifyToken, requireRole };
