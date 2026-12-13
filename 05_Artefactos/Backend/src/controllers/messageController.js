/**
 * Mensagens: mensagens de canal (só membros da comunidade) e mensagens diretas (DM)
 * entre utilizadores.
 */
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
      return res.status(400).json({ message: 'Invalid IDs.' });
    }

    const isMember = await Message.isCommunityMember(communityId, userId);
    if (!isMember) {
      return res.status(403).json({
        message: "You need to be a community member to see this channel's messages.",
      });
    }

    const channel = await Channel.findById(channelId);
    if (!channel || Number(channel.community_id) !== communityId) {
      return res.status(404).json({ message: 'Channel not found in this community.' });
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
    console.error('Error fetching channel messages:', error);
    return res.status(500).json({ message: 'Internal error fetching channel messages.' });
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
      return res.status(400).json({ message: 'Invalid IDs.' });
    }

    if (typeof content !== 'string' || content.trim().length === 0) {
      return res.status(400).json({ message: 'The message cannot be empty.' });
    }

    const isMember = await Message.isCommunityMember(communityId, userId);
    if (!isMember) {
      return res.status(403).json({
        message: 'You need to be a community member to send messages in this channel.',
      });
    }

    const channel = await Channel.findById(channelId);
    if (!channel || Number(channel.community_id) !== communityId) {
      return res.status(404).json({ message: 'Channel not found in this community.' });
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
    console.error('Error sending channel message:', error);
    return res.status(500).json({ message: 'Internal error sending channel message.' });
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
    console.error('Error listing DM conversations:', error);
    return res.status(500).json({ message: 'Internal error listing DM conversations.' });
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
    console.error('Error listing DM contacts:', error);
    return res.status(500).json({ message: 'Internal error listing DM contacts.' });
  }
};

// GET /api/messages/dm/:otherUserId
exports.getDirectMessages = async (req, res) => {
  try {
    const currentUserId = Number(req.user.id);
    const otherUserId = Number(req.params.otherUserId);

    if (!Number.isInteger(otherUserId) || otherUserId <= 0) {
      return res.status(400).json({ message: 'Invalid user ID.' });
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
    console.error('Error fetching direct messages:', error);
    return res.status(500).json({ message: 'Internal error fetching direct messages.' });
  }
};

// POST /api/messages/dm/:otherUserId
exports.sendDirectMessage = async (req, res) => {
  try {
    const senderId = Number(req.user.id);
    const receiverId = Number(req.params.otherUserId);
    const { content } = req.body;

    if (!Number.isInteger(receiverId) || receiverId <= 0) {
      return res.status(400).json({ message: 'Invalid recipient ID.' });
    }

    if (senderId === receiverId) {
      return res.status(400).json({
        message: "You can't send a direct message to yourself.",
      });
    }

    if (typeof content !== 'string' || content.trim().length === 0) {
      return res.status(400).json({ message: 'The message cannot be empty.' });
    }

    const [targetRows] = await db.query(
      'SELECT id FROM users WHERE id = ? LIMIT 1',
      [receiverId]
    );
    if (!targetRows.length) {
      return res.status(404).json({ message: 'Recipient not found.' });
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
    console.error('Error sending direct message:', error);
    return res.status(500).json({ message: 'Internal error sending direct message.' });
  }
};