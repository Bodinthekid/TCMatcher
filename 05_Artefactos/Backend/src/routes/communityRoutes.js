/**
 * Rotas das comunidades: /api/communities (todas exigem sessão).
 */
const express = require('express');
const router = express.Router();
const communityController = require('../controllers/communityController');
const channelRoutes = require('./channelRoutes');
const auth = require('../middleware/auth');
const uploadCommunityIconMiddleware = require('../middleware/uploadCommunityIcon');

// Rotas de comunidades
router.get('/', auth, communityController.listCommunities);
router.get('/:id', auth, communityController.getCommunityById);
router.post('/', auth, communityController.createCommunity);
router.post('/:id/join', auth, communityController.joinCommunity);
router.post('/:id/leave', auth, communityController.leaveCommunity);
router.put('/:id', auth, communityController.updateCommunity);
router.delete('/:id', auth, communityController.deleteCommunity);
router.post('/:id/icon',auth,uploadCommunityIconMiddleware,communityController.uploadCommunityIcon);
router.get('/:id/members', auth, communityController.getCommunityMembers);
router.delete('/:id/members/:memberId',auth,communityController.removeCommunityMember);


// Rotas aninhadas de canais dentro de uma comunidade:
// /api/communities/:communityId/channels
router.use('/:communityId/channels', channelRoutes);

module.exports = router;