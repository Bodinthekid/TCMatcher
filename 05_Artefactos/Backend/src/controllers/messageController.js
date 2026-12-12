const db = require('../config/data_base');
const Message = require('../models/Message');
const Channel = require('../models/Channel');

// GET /api/communities/:communityId/channels/:channelId/messages
exports.getChannelMessages = async (req, res) => {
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
      return res.status(400).json({ message: 'IDs inválidos.' });
    }

    const isMember = await Message.isCommunityMember(communityId, userId);
    if (!isMember) {
      return res.status(403).json({
        message: 'Precisa de pertencer à comunidade para ver as mensagens deste canal.',
      });
    }

    const channel = await Channel.findById(channelId);
    if (!channel || Number(channel.community_id) !== communityId) {
      return res.status(404).json({ message: 'Canal não encontrado nesta comunidade.' });
    }

    // Marca o canal como lido para o utilizador atual antes de retornar as mensagens.
    if (typeof Message.markChannelAsRead === 'function') {
      await Message.markChannelAsRead(channelId, userId);
    }

    const messages = await Message.findChannelMessages(channelId, req.query.limit);
    return res.status(200).json({
      success: true,
      messages,
    });
  } catch (error) {
    console.error('Erro ao buscar mensagens do canal:', error);
    return res.status(500).json({ message: 'Erro interno ao buscar mensagens do canal.' });
  }
};

// POST /api/communities/:communityId/channels/:channelId/messages
exports.sendChannelMessage = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.communityId);
    const channelId = Number(req.params.channelId);
    const { content } = req.body;

    if (
      !Number.isInteger(communityId) ||
      communityId <= 0 ||
      !Number.isInteger(channelId) ||
      channelId <= 0
    ) {
      return res.status(400).json({ message: 'IDs inválidos.' });
    }

    if (typeof content !== 'string' || content.trim().length === 0) {
      return res.status(400).json({ message: 'A mensagem não pode estar vazia.' });
    }

    const isMember = await Message.isCommunityMember(communityId, userId);
    if (!isMember) {
      return res.status(403).json({
        message: 'Precisa de pertencer à comunidade para enviar mensagens neste canal.',
      });
    }

    const channel = await Channel.findById(channelId);
    if (!channel || Number(channel.community_id) !== communityId) {
      return res.status(404).json({ message: 'Canal não encontrado nesta comunidade.' });
    }

    const message = await Message.createChannelMessage({
      channel_id: channelId,
      sender_id: userId,
      content,
    });

    return res.status(201).json({
      success: true,
      message,
    });
  } catch (error) {
    console.error('Erro ao enviar mensagem no canal:', error);
    return res.status(500).json({ message: 'Erro interno ao enviar mensagem no canal.' });
  }
};

// GET /api/messages/dm/threads
exports.getDirectThreads = async (req, res) => {
  try {
    const currentUserId = Number(req.user.id);
    const threads = await Message.findDirectThreads(currentUserId);
    return res.status(200).json({
      success: true,
      threads,
    });
  } catch (error) {
    console.error('Erro ao listar conversas de DM:', error);
    return res.status(500).json({ message: 'Erro interno ao listar conversas de DM.' });
  }
};

// GET /api/messages/dm/contacts
exports.getDmContacts = async (req, res) => {
  try {
    const currentUserId = Number(req.user.id);
    const contacts = await Message.findConnectedPlayersForDm(currentUserId);
    return res.status(200).json({
      success: true,
      contacts,
    });
  } catch (error) {
    console.error('Erro ao listar contactos para DM:', error);
    return res.status(500).json({ message: 'Erro interno ao listar contactos para DM.' });
  }
};

// GET /api/messages/dm/:otherUserId
exports.getDirectMessages = async (req, res) => {
  try {
    const currentUserId = Number(req.user.id);
    const otherUserId = Number(req.params.otherUserId);

    if (!Number.isInteger(otherUserId) || otherUserId <= 0) {
      return res.status(400).json({ message: 'ID de utilizador inválido.' });
    }

    await Message.markDirectMessagesAsRead(currentUserId, otherUserId);
    const messages = await Message.findDirectMessages(
      currentUserId,
      otherUserId,
      req.query.limit
    );

    return res.status(200).json({
      success: true,
      messages,
    });
  } catch (error) {
    console.error('Erro ao buscar mensagens diretas:', error);
    return res.status(500).json({ message: 'Erro interno ao buscar mensagens diretas.' });
  }
};

// POST /api/messages/dm/:otherUserId
exports.sendDirectMessage = async (req, res) => {
  try {
    const senderId = Number(req.user.id);
    const receiverId = Number(req.params.otherUserId);
    const { content } = req.body;

    if (!Number.isInteger(receiverId) || receiverId <= 0) {
      return res.status(400).json({ message: 'ID de destinatário inválido.' });
    }

    if (senderId === receiverId) {
      return res.status(400).json({
        message: 'Não é possível enviar mensagem direta para si mesmo.',
      });
    }

    if (typeof content !== 'string' || content.trim().length === 0) {
      return res.status(400).json({ message: 'A mensagem não pode estar vazia.' });
    }

    const [targetRows] = await db.query(
      'SELECT id FROM users WHERE id = ? LIMIT 1',
      [receiverId]
    );
    if (!targetRows.length) {
      return res.status(404).json({ message: 'Destinatário não encontrado.' });
    }

    const message = await Message.createDirectMessage({
      sender_id: senderId,
      receiver_id: receiverId,
      content,
    });

    return res.status(201).json({
      success: true,
      message,
    });
  } catch (error) {
    console.error('Erro ao enviar mensagem direta:', error);
    return res.status(500).json({ message: 'Erro interno ao enviar mensagem direta.' });
  }
};