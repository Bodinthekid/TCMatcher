const express = require('express');
const rateLimit = require('express-rate-limit');
const auth = require('../middleware/auth');
const playerController = require('../controllers/playerController');

const router = express.Router();

const playersLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 60,
  standardHeaders: true,
  legacyHeaders: false,
  message: { message: 'Demasiados pedidos. Tenta novamente dentro de instantes.' },
});

router.use(auth, playersLimiter);

router.get('/me/profile', playerController.getMyProfile);
router.put('/me/profile', playerController.updateMyProfile);
router.get('/:userId/profile', playerController.getPlayerProfile);

router.put('/me/location', playerController.updateMyLocation);
router.delete('/me/location', playerController.stopSharing);
router.get('/nearby', playerController.getNearbyPlayers);

module.exports = router;
