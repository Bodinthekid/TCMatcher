const express = require('express');
const router = express.Router();
const auth = require('../middleware/auth');
const storeController = require('../controllers/storeController');

// GET /api/stores - Lista todas as lojas
router.get('/', storeController.getAllStores);

// GET /api/stores/user/:userId - Busca os dados da loja de um utilizador específico
router.get('/user/:userId', storeController.getStoreByUserId);

// GET /api/stores/nearby - Pesquisa automática de lojas
router.get('/nearby', storeController.getNearbyStores);

// POST /api/stores/claim - Reivindicar loja do mapa (protegida por JWT)
router.post('/claim', auth, storeController.claimStore);

// PUT /api/stores/me - Atualiza os dados da loja do utilizador autenticado (protegida por JWT)
router.put('/me', auth, storeController.updateMyStore);

// GET /api/stores/country - Lista lojas de um país
//router.get('/country', storeController.getStoresByCountry);

module.exports = router;