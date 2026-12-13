/**
 * Rotas das partidas: /api/matches (sessão obrigatória e limite de pedidos por minuto).
 */
const express = require('express');
const rateLimit = require('express-rate-limit');
const auth = require('../middleware/auth');
const matchController = require('../controllers/matchController');

const router = express.Router();

const matchesLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 60,
  standardHeaders: true,
  legacyHeaders: false,
  message: { message: 'Too many requests. Please try again in a moment.' },
});

router.use(auth, matchesLimiter);

router.post('/', matchController.createMatch);
// QR code (antes das rotas com :id)
router.post('/qr', matchController.createQrMatch);
router.post('/join-qr', matchController.joinByQr);
router.get('/active', matchController.getMyActiveMatches);
router.get('/:id', matchController.getMatchById);
router.post('/:id/accept', matchController.acceptMatch);
router.post('/:id/decline', matchController.declineMatch);
router.post('/:id/start', matchController.startMatch);
router.post('/:id/finish', matchController.finishMatch);
router.post('/:id/report', matchController.reportResult);
router.post('/:id/rate', matchController.rateMatch);
router.post('/:id/cancel', matchController.cancelMatch);
router.post('/:id/abandon', matchController.abandonMatch);
router.post('/:id/qr-token', matchController.refreshQrToken);
router.post('/:id/rematch', matchController.rematch);

const chatLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 40,
  standardHeaders: true,
  legacyHeaders: false,
  message: { message: 'Too many messages. Please wait a moment.' },
});
router.get('/:id/messages', matchController.getChatMessages);
router.post('/:id/messages', chatLimiter, matchController.sendChatMessage);

module.exports = router;
