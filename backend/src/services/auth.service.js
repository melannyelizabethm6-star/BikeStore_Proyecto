const bcrypt = require('bcrypt');
const env = require('../config/env');
const { query } = require('../config/db');
const AppError = require('../utils/AppError');
const { firmar, verificar } = require('../utils/jwt');
const {
  MSG_INCOMPLETO, esVacio, esCorreo, normalizarRespuesta, validarPasswordNueva
} = require('../utils/validators');

const MAX_INTENTOS = 3;
const BLOQUEO_MIN = 15;

const listarPreguntas = () => query('SELECT id_pregunta, texto_pregunta FROM pregunta_seguridad ORDER BY id_pregunta');

async function registrar({ nombre_usuario, correo_usuario, password_usuario, id_pregunta, respuesta_usuario }) {
  if ([nombre_usuario, correo_usuario, password_usuario, id_pregunta, respuesta_usuario].some(esVacio)) {
    throw new AppError(MSG_INCOMPLETO, 400);
  }
  if ([nombre_usuario, correo_usuario, password_usuario, respuesta_usuario].some((v) => typeof v !== 'string')) {
    throw new AppError('Los datos del registro deben ser texto', 400);
  }
  // Mismos límites que las columnas de la BD (nombre 100 y correo 120)
  if (nombre_usuario.trim().length > 100) throw new AppError('El nombre admite máximo 100 caracteres', 400);
  // El nombre de una persona: solo letras (con tildes, ü y ñ) y espacios
  if (!/^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ ]+$/.test(nombre_usuario.trim())) throw new AppError('El nombre solo puede tener letras y espacios', 400);
  if (correo_usuario.trim().length > 120) throw new AppError('El correo electrónico admite máximo 120 caracteres', 400);
  if (!esCorreo(correo_usuario)) throw new AppError('El correo electrónico no tiene un formato válido', 400);
  if (!/^\d+$/.test(String(id_pregunta))) throw new AppError('La pregunta personal seleccionada no existe', 400);
  validarPasswordNueva(password_usuario);
  const rta = normalizarRespuesta(respuesta_usuario);
  if (rta.length < 3) throw new AppError('La respuesta a la pregunta personal debe tener mínimo 3 caracteres', 400);
  // Máximo 64, igual que la contraseña: bcrypt solo usa los primeros 72 bytes
  if (rta.length > 64) throw new AppError('La respuesta a la pregunta personal admite máximo 64 caracteres', 400);

  const [preg] = await query('SELECT id_pregunta FROM pregunta_seguridad WHERE id_pregunta = ?', [id_pregunta]);
  if (!preg) throw new AppError('La pregunta personal seleccionada no existe', 400);

  const correo = String(correo_usuario).trim().toLowerCase();
  const [existe] = await query('SELECT id_usuario FROM usuario WHERE correo_usuario = ?', [correo]);
  if (existe) throw new AppError('El correo electrónico ya está registrado', 409);

  const hash = await bcrypt.hash(password_usuario, env.bcryptRounds);
  const hashRta = await bcrypt.hash(rta, env.bcryptRounds);
  const r = await query(
    `INSERT INTO usuario (id_pregunta, nombre_usuario, correo_usuario, password_usuario, respuesta_usuario)
     VALUES (?, ?, ?, ?, ?)`,
    [id_pregunta, String(nombre_usuario).trim(), correo, hash, hashRta]
  );
  return { id_usuario: r.insertId, nombre_usuario: String(nombre_usuario).trim(), correo_usuario: correo, rol_usuario: 'Cliente' };
}

async function login({ correo_usuario, password_usuario }) {
  if (esVacio(correo_usuario) || esVacio(password_usuario)) throw new AppError(MSG_INCOMPLETO, 400);
  if (typeof correo_usuario !== 'string' || typeof password_usuario !== 'string') throw new AppError('Correo o contraseña incorrectos', 401);
  const [u] = await query('SELECT * FROM usuario WHERE correo_usuario = ?', [correo_usuario.trim().toLowerCase()]);
  const ok = u && (await bcrypt.compare(password_usuario, u.password_usuario));
  if (!ok) throw new AppError('Correo o contraseña incorrectos', 401);
  if (u.estado_usuario !== 'Activo') {
    throw new AppError('Su cuenta se encuentra inactiva. Comuníquese con el administrador', 403);
  }
  const token = firmar({ id_usuario: u.id_usuario, rol: u.rol_usuario, proposito: 'acceso' });
  return {
    token,
    usuario: { id_usuario: u.id_usuario, nombre_usuario: u.nombre_usuario, correo_usuario: u.correo_usuario, rol_usuario: u.rol_usuario },
    redireccion: u.rol_usuario === 'Administrador' ? '/admin/tablero' : '/catalogo'
  };
}

async function perfil(id) {
  const [u] = await query(
    `SELECT u.id_usuario, u.nombre_usuario, u.correo_usuario, u.rol_usuario, u.estado_usuario, p.texto_pregunta
       FROM usuario u JOIN pregunta_seguridad p ON p.id_pregunta = u.id_pregunta WHERE u.id_usuario = ?`, [id]);
  return u;
}

// ----- Recuperación de contraseña (HU 03) -----
async function cargarParaRecuperar(correo) {
  if (esVacio(correo)) throw new AppError(MSG_INCOMPLETO, 400);
  const [u] = await query(
    `SELECT u.*, p.texto_pregunta, TIMESTAMPDIFF(SECOND, NOW(), u.bloqueado_hasta) AS seg_bloqueo
       FROM usuario u JOIN pregunta_seguridad p ON p.id_pregunta = u.id_pregunta
      WHERE u.correo_usuario = ?`, [String(correo).trim().toLowerCase()]);
  if (!u) throw new AppError('No existe una cuenta registrada con ese correo', 404);
  if (u.estado_usuario !== 'Activo') throw new AppError('Su cuenta se encuentra inactiva. Comuníquese con el administrador', 403);
  return u;
}

function verificarBloqueo(u) {
  if (u.bloqueado_hasta && u.seg_bloqueo > 0) {
    const min = Math.ceil(u.seg_bloqueo / 60);
    throw new AppError(`Recuperación bloqueada por demasiados intentos. Intente de nuevo en ${min} minuto(s)`, 429);
  }
}

async function obtenerPregunta({ correo_usuario }) {
  const u = await cargarParaRecuperar(correo_usuario);
  verificarBloqueo(u);
  return { correo_usuario: u.correo_usuario, id_pregunta: u.id_pregunta, texto_pregunta: u.texto_pregunta };
}

async function verificarRespuesta({ correo_usuario, respuesta_usuario }) {
  if (esVacio(respuesta_usuario)) throw new AppError(MSG_INCOMPLETO, 400);
  const u = await cargarParaRecuperar(correo_usuario);
  verificarBloqueo(u);
  // bloqueo vencido: se reinicia el contador
  if (u.bloqueado_hasta) {
    await query('UPDATE usuario SET intentos_fallidos = 0, bloqueado_hasta = NULL WHERE id_usuario = ?', [u.id_usuario]);
    u.intentos_fallidos = 0;
  }
  const coincide = await bcrypt.compare(normalizarRespuesta(respuesta_usuario), u.respuesta_usuario);
  if (!coincide) {
    const intentos = u.intentos_fallidos + 1;
    if (intentos >= MAX_INTENTOS) {
      await query(
        'UPDATE usuario SET intentos_fallidos = ?, bloqueado_hasta = DATE_ADD(NOW(), INTERVAL ? MINUTE) WHERE id_usuario = ?',
        [MAX_INTENTOS, BLOQUEO_MIN, u.id_usuario]);
      throw new AppError(`Respuesta incorrecta. Se agotaron los ${MAX_INTENTOS} intentos: la recuperación queda bloqueada ${BLOQUEO_MIN} minutos`, 429);
    }
    await query('UPDATE usuario SET intentos_fallidos = ? WHERE id_usuario = ?', [intentos, u.id_usuario]);
    throw new AppError(`Respuesta incorrecta. Le quedan ${MAX_INTENTOS - intentos} intento(s)`, 401);
  }
  await query('UPDATE usuario SET intentos_fallidos = 0, bloqueado_hasta = NULL WHERE id_usuario = ?', [u.id_usuario]);
  const token_recuperacion = firmar({ id_usuario: u.id_usuario, proposito: 'recuperacion' }, '10m');
  return { token_recuperacion };
}

async function restablecerPassword({ token_recuperacion, password_nueva }) {
  if (esVacio(token_recuperacion) || esVacio(password_nueva)) throw new AppError(MSG_INCOMPLETO, 400);
  let payload;
  try { payload = verificar(token_recuperacion); } catch { throw new AppError('El token de recuperación es inválido o venció', 401); }
  if (payload.proposito !== 'recuperacion') throw new AppError('El token de recuperación es inválido', 401);
  validarPasswordNueva(password_nueva);
  const hash = await bcrypt.hash(password_nueva, env.bcryptRounds);
  await query('UPDATE usuario SET password_usuario = ?, intentos_fallidos = 0, bloqueado_hasta = NULL WHERE id_usuario = ?', [hash, payload.id_usuario]);
}

module.exports = { listarPreguntas, registrar, login, perfil, obtenerPregunta, verificarRespuesta, restablecerPassword };
