/**
 * Rotas das notificações: /api/notifications (sessão obrigatória, com limite de pedidos).
 */
const express = require('express');
const rateLimit = require('express-rate-limit');
const auth = require('../middleware/auth');
const notificationController = require('../controllers/notificationController');

const router = express.Router();

const notificationsLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 60,
  standardHeaders: true,
  legacyHeaders: false,
  message: { message: 'Too many requests. Please try again in a moment.' },
});

router.use(auth, notificationsLimiter);

router.get('/me', notificationController.getMyNotifications);
router.patch('/me/read', notificationController.markAllRead);

module.exports = router;
