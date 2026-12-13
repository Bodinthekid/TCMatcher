/**
 * Rotas das conexões: /api/connections (todas exigem sessão).
 */
const express = require('express');
const router = express.Router();
const authMiddleware = require('../middleware/auth');
const connectionController = require('../controllers/connectionController');

router.get('/me/pending', authMiddleware, connectionController.getMyPendingRequests);
router.get('/user/:userId', authMiddleware, connectionController.getUserConnections);
router.post('/request/:targetUserId', authMiddleware, connectionController.sendRequest);
router.patch('/:connectionId/respond', authMiddleware, connectionController.respondRequest);
router.delete('/:targetUserId', authMiddleware, connectionController.removeConnection);

module.exports = router;