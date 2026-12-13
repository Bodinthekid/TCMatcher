/**
 * Canais das comunidades: listar, criar e apagar.
 * Só o criador (dono) da comunidade pode criar ou apagar canais.
 */
const Channel = require('../models/Channel');
const Community = require('../models/Community');

// GET /api/communities/:communityId/channels
exports.listChannels = async (req, res) => {
  try {
    const communityId = Number(req.params.communityId);
    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'Invalid community ID.' });
    }

    const community = await Community.findById(communityId, req.user?.id || null);
    if (!community) {
      return res.status(404).json({ message: 'Community not found.' });
    }

    const channels = await Channel.findByCommunityId(communityId);
    return res.status(200).json({
      success: true,
      channels,
    });
  } catch (error) {
    console.error('Error listing channels:', error);
    return res.status(500).json({ message: 'Internal error listing channels.' });
  }
};

// POST /api/communities/:communityId/channels
exports.createChannel = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.communityId);
    const { name, category } = req.body;

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'Invalid community ID.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Community not found.' });
    }

    // Mesma lógica de gestão de Eventos: apenas o criador da comunidade cria canais
    if (Number(community.owner_id) !== userId) {
      return res.status(403).json({
        message: 'Only the community creator can create channels.',
      });
    }

    const normalized = Channel.normalizeName(name);
    if (!normalized || normalized.length < 2) {
      return res.status(400).json({
        message: 'Invalid channel name (minimum 2 characters).',
      });
    }

    const channel = await Channel.create({
      community_id: communityId,
      name: normalized,
      category,
      created_by: userId,
    });

    return res.status(201).json({
      success: true,
      channel,
    });
  } catch (error) {
    console.error('Error creating channel:', error);
    return res.status(500).json({ message: 'Internal error creating channel.' });
  }
};

// DELETE /api/communities/:communityId/channels/:channelId
exports.deleteChannel = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.communityId);
    const channelId = Number(req.params.channelId);

    if (
      !Number.isInteger(communityId) ||
      communityId <= 0 ||
      !Number.isInteger(channelId) ||
      channelId <= 0
    ) {
      return res.status(400).json({ message: 'Invalid parameters.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Community not found.' });
    }

    if (Number(community.owner_id) !== userId) {
      return res.status(403).json({
        message: 'Only the community creator can delete channels.',
      });
    }

    const channel = await Channel.findById(channelId);
    if (!channel || Number(channel.community_id) !== communityId) {
      return res.status(404).json({ message: 'Channel not found in this community.' });
    }

    await Channel.delete(channelId);
    return res.status(200).json({
      success: true,
      deleted_id: channelId,
    });
  } catch (error) {
    console.error('Error deleting channel:', error);
    return res.status(500).json({ message: 'Internal error deleting channel.' });
  }
};