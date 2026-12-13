/**
 * Rotas do matchmaking: /api/matchmaking (formatos, candidatos e pesquisa).
 */
const express = require('express');
const rateLimit = require('express-rate-limit');
const auth = require('../middleware/auth');
const matchmakingController = require('../controllers/matchmakingController');

const router = express.Router();

const limiterMessage = { message: 'Too many requests. Please try again in a moment.' };

// Limite geral do matchmaking (por IP)
const matchmakingLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 60,
  standardHeaders: true,
  legacyHeaders: false,
  message: limiterMessage,
});

// Limite mais apertado para a busca, para não servir para listar todos os utilizadores
const searchLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 30,
  standardHeaders: true,
  legacyHeaders: false,
  message: limiterMessage,
});

router.use(auth, matchmakingLimiter);

router.get('/formats', matchmakingController.getFormats);
router.get('/candidates', matchmakingController.getCandidates);
router.get('/players/search', searchLimiter, matchmakingController.searchPlayers);

module.exports = router;
