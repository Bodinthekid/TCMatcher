/**
 * Rotas das lojas: /api/stores (públicas, da própria loja, admin e avaliações).
 */
const express = require('express');
const rateLimit = require('express-rate-limit');
const auth = require('../middleware/auth');
const optionalAuth = require('../middleware/optionalAuth');
const uploadBanner = require('../middleware/uploadBanner');
const storeController = require('../controllers/storeController');

const router = express.Router();

const storesLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 60,
  standardHeaders: true,
  legacyHeaders: false,
  message: { message: 'Too many requests. Please try again in a moment.' },
});
router.use(storesLimiter);

// Públicas
router.get('/', storeController.getAllStores);
router.get('/nearby', storeController.getNearbyStores);
router.get('/user/:userId', storeController.getStoreByUserId);

// Conta de loja (sessão)
router.get('/me', auth, storeController.getMyStore);
router.put('/me', auth, storeController.updateMyStore);
router.post('/me/banner', auth, uploadBanner, storeController.uploadMyBanner);
router.post('/me/claim', auth, storeController.claimStore);
router.post('/claim', auth, storeController.claimStore); // compatibilidade
router.get('/me/players-nearby', auth, storeController.getPlayersNearMyStore);

// Administração (account_type ADMIN)
router.get('/pending', auth, storeController.getPendingStores);
router.post('/:userId/approve', auth, storeController.setStoreStatus('approved'));
router.post('/:userId/reject', auth, storeController.setStoreStatus('rejected'));

// Perfil público e avaliações
router.get('/:userId/profile', optionalAuth, storeController.getStoreProfile);
router.post('/:userId/rate', auth, storeController.rateStore);

module.exports = router;
