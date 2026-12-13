/**
 * Middleware de autenticação: exige o cabeçalho "Authorization: Bearer <token>",
 * valida o JWT e coloca o utilizador em req.user. Sem token válido responde 401.
 */
const jwt = require('jsonwebtoken');

module.exports = (req, res, next) => {
  const authHeader = req.headers.authorization || '';
  const token = authHeader.startsWith('Bearer ')
    ? authHeader.slice(7).trim()
    : null;

  if (!token) {
    return res.status(401).json({
      message: 'Not authenticated. Missing token.',
    });
  }

  if (!process.env.JWT_SECRET) {
    console.error('JWT_SECRET is not set in .env');
    return res.status(500).json({
      message: 'Internal authentication configuration error.',
    });
  }

  try {
    const payload = jwt.verify(token, process.env.JWT_SECRET);
    req.user = {
      id: payload.id,
      account_type: payload.account_type ?? null,
    };
    return next();
  } catch (error) {
    return res.status(401).json({
      message: 'Invalid or expired session.',
    });
  }
};
