const express = require('express');
const rateLimit = require('express-rate-limit');
const auth = require('../middleware/auth');
const playerController = require('../controllers/playerController');

const router = express.Router();

// Limita o número de pedidos por minuto para evitar abuso/sondagens
const playersLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 60,
  standardHeaders: true,
  legacyHeaders: false,
  message: { message: 'Demasiados pedidos. Tenta novamente dentro de instantes.' },
});

// Todas as rotas abaixo exigem token JWT válido (req.user.id)
router.use(auth, playersLimiter);

// --- Perfil do jogador autenticado ---
router.get('/me/profile', playerController.getMyProfile);
router.put('/me/profile', playerController.updateMyProfile);

// --- Localização e proximidade (já existentes) ---
router.put('/me/location', playerController.updateMyLocation);
router.delete('/me/location', playerController.stopSharing);
router.get('/nearby', playerController.getNearbyPlayers);

module.exports = router;