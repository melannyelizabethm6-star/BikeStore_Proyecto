const { query } = require('../config/db');
const AppError = require('../utils/AppError');

const ROLES = ['Cliente', 'Administrador'];
const ESTADOS = ['Activo', 'Inactivo'];
const COLS = 'id_usuario, nombre_usuario, correo_usuario, rol_usuario, estado_usuario';

async function listar({ buscar, rol, estado }) {
  const where = []; const params = [];
  if (buscar) { where.push('(nombre_usuario LIKE ? OR correo_usuario LIKE ?)'); params.push(`%${buscar}%`, `%${buscar}%`); }
  if (rol) { if (!ROLES.includes(rol)) throw new AppError('Rol inválido', 400); where.push('rol_usuario = ?'); params.push(rol); }
  if (estado) { if (!ESTADOS.includes(estado)) throw new AppError('Estado inválido', 400); where.push('estado_usuario = ?'); params.push(estado); }
  return query(`SELECT ${COLS} FROM usuario ${where.length ? 'WHERE ' + where.join(' AND ') : ''} ORDER BY id_usuario`, params);
}

async function obtener(id) {
  const [u] = await query(`SELECT ${COLS} FROM usuario WHERE id_usuario = ?`, [id]);
  if (!u) throw new AppError('El usuario no existe', 404);
  return u;
}

async function totalAdminsActivos() {
  const [{ t }] = await query("SELECT COUNT(*) AS t FROM usuario WHERE rol_usuario='Administrador' AND estado_usuario='Activo'");
  return t;
}

async function cambiarRol(id, { rol_usuario }, idAdmin) {
  if (!ROLES.includes(rol_usuario)) throw new AppError("Rol inválido (use 'Cliente' o 'Administrador')", 400);
  const u = await obtener(id);
  if (u.rol_usuario === rol_usuario) throw new AppError(`El usuario ya tiene el rol ${rol_usuario}. Seleccione un rol distinto`, 409);
  if (u.rol_usuario === 'Administrador' && u.estado_usuario === 'Activo' && (await totalAdminsActivos()) <= 1) {
    throw new AppError('Debe conservarse al menos un usuario con rol Administrador', 409);
  }
  await query('UPDATE usuario SET rol_usuario = ? WHERE id_usuario = ?', [rol_usuario, id]);
  return obtener(id);
}

async function cambiarEstado(id, { estado_usuario }, idAdmin) {
  if (!ESTADOS.includes(estado_usuario)) throw new AppError("Estado inválido (use 'Activo' o 'Inactivo')", 400);
  const u = await obtener(id);
  if (estado_usuario === 'Inactivo' && u.id_usuario === idAdmin) {
    throw new AppError('El administrador no puede desactivar su propia cuenta', 409);
  }
  if (u.estado_usuario === estado_usuario) throw new AppError(`La cuenta ya está en estado ${estado_usuario}`, 409);
  if (estado_usuario === 'Inactivo' && u.rol_usuario === 'Administrador' && (await totalAdminsActivos()) <= 1) {
    throw new AppError('Debe conservarse al menos un usuario con rol Administrador', 409);
  }
  await query('UPDATE usuario SET estado_usuario = ? WHERE id_usuario = ?', [estado_usuario, id]);
  return obtener(id);
}

module.exports = { listar, obtener, cambiarRol, cambiarEstado };
