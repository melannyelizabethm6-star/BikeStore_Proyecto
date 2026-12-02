const bcrypt = require('bcrypt');
const env = require('../config/env');
const { query } = require('../config/db');
const { normalizarRespuesta } = require('../utils/validators');

// Crea el primer administrador si todavía no hay ninguno
async function seedAdmin() {
  const [{ total }] = await query("SELECT COUNT(*) AS total FROM usuario WHERE rol_usuario = 'Administrador'");
  if (total > 0) return;
  const [pregunta] = await query('SELECT id_pregunta FROM pregunta_seguridad ORDER BY id_pregunta LIMIT 1');
  if (!pregunta) throw new Error('No hay preguntas de seguridad (ejecute sql/bikestore_completo.sql)');
  const hash = await bcrypt.hash(env.admin.password, env.bcryptRounds);
  const hashRta = await bcrypt.hash(normalizarRespuesta(env.admin.respuesta), env.bcryptRounds);
  await query(
    `INSERT INTO usuario (id_pregunta, nombre_usuario, correo_usuario, password_usuario, respuesta_usuario, rol_usuario)
     VALUES (?, ?, ?, ?, ?, 'Administrador')`,
    [pregunta.id_pregunta, env.admin.nombre, env.admin.email.toLowerCase(), hash, hashRta]
  );
  console.log(`Administrador inicial creado: ${env.admin.email}`);
}
module.exports = seedAdmin;
