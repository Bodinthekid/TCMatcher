const Channel = require('../models/Channel');
const Community = require('../models/Community');

// GET /api/communities/:communityId/channels
exports.listChannels = async (req, res) => {
  try {
    const communityId = Number(req.params.communityId);
    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'ID de comunidade inválido.' });
    }

    const community = await Community.findById(communityId, req.user?.id || null);
    if (!community) {
      return res.status(404).json({ message: 'Comunidade não encontrada.' });
    }

    const channels = await Channel.findByCommunityId(communityId);
    return res.status(200).json({
      success: true,
      channels,
    });
  } catch (error) {
    console.error('Erro ao listar canais:', error);
    return res.status(500).json({ message: 'Erro interno ao listar canais.' });
  }
};

// POST /api/communities/:communityId/channels
exports.createChannel = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.communityId);
    const { name, category } = req.body;

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'ID de comunidade inválido.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Comunidade não encontrada.' });
    }

    // Mesma lógica de gestão de Eventos: apenas o criador da comunidade cria canais
    if (Number(community.owner_id) !== userId) {
      return res.status(403).json({
        message: 'Apenas o criador da comunidade pode criar canais.',
      });
    }

    const normalized = Channel.normalizeName(name);
    if (!normalized || normalized.length < 2) {
      return res.status(400).json({
        message: 'Nome de canal inválido (mínimo de 2 caracteres).',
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
    console.error('Erro ao criar canal:', error);
    return res.status(500).json({ message: 'Erro interno ao criar canal.' });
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
      return res.status(400).json({ message: 'Parâmetros inválidos.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Comunidade não encontrada.' });
    }

    if (Number(community.owner_id) !== userId) {
      return res.status(403).json({
        message: 'Apenas o criador da comunidade pode apagar canais.',
      });
    }

    const channel = await Channel.findById(channelId);
    if (!channel || Number(channel.community_id) !== communityId) {
      return res.status(404).json({ message: 'Canal não encontrado nesta comunidade.' });
    }

    await Channel.delete(channelId);
    return res.status(200).json({
      success: true,
      deleted_id: channelId,
    });
  } catch (error) {
    console.error('Erro ao apagar canal:', error);
    return res.status(500).json({ message: 'Erro interno ao apagar canal.' });
  }
};