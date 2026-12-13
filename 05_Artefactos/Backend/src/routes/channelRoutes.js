/**
 * Rotas dos canais: /api/communities/:communityId/channels (e as mensagens de canal).
 */
const express = require('express');
const router = express.Router({ mergeParams: true });
const channelController = require('../controllers/channelController');
const messageController = require('../controllers/messageController');
const auth = require('../middleware/auth');

router.get('/', auth, channelController.listChannels);
router.post('/', auth, channelController.createChannel);
router.delete('/:channelId', auth, channelController.deleteChannel);

// Mensagens dentro de um canal:
// /api/communities/:communityId/channels/:channelId/messages
router.get('/:channelId/messages', auth, messageController.getChannelMessages);
router.post('/:channelId/messages', auth, messageController.sendChannelMessage);

module.exports = router;