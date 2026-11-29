const jwt = require('jsonwebtoken');
const env = require('../config/env');

function firmar(payload, expiresIn = env.jwtExpiresIn) {
  return jwt.sign(payload, env.jwtSecret, { expiresIn });
}
function verificar(token) {
  return jwt.verify(token, env.jwtSecret);
}
module.exports = { firmar, verificar };
