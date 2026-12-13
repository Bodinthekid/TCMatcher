const jwt = require('jsonwebtoken');

/**
 * Como o `auth`, mas não obriga a ter sessão: se houver um token válido,
 * preenche `req.user`; se não houver (ou for inválido), segue como visitante.
 * Usado em rotas públicas que mostram mais coisas a quem tem sessão
 * (ex.: torneios privados de que o utilizador faz parte).
 */
module.exports = (req, res, next) => {
  const authHeader = req.headers.authorization || '';
  const token = authHeader.startsWith('Bearer ') ? authHeader.slice(7).trim() : null;
  if (token && process.env.JWT_SECRET) {
    try {
      const payload = jwt.verify(token, process.env.JWT_SECRET);
      req.user = { id: payload.id };
    } catch (_) {
      // Token inválido/expirado: continua como visitante
    }
  }
  return next();
};
