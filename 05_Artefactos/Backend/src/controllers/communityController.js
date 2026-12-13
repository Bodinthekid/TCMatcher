/**
 * Comunidades: listar, ver, criar, entrar, sair, editar, mudar ícone, apagar e gerir
 * membros. As operações de gestão só são permitidas ao dono (owner_id).
 */
const fs = require('fs');
const path = require('path');
const db = require('../config/data_base');
const Community = require('../models/Community');
const Notification = require('../models/Notification');

// GET /api/communities (suporta ?mine=true ou ?joined=true)
exports.listCommunities = async (req, res) => {
  try {
    const currentUserId = req.user?.id ? Number(req.user.id) : null;
    const onlyMember = req.query.joined === 'true' || req.query.mine === 'true';

    const communities = await Community.findAll({
      currentUserId,
      onlyMember,
    });

    return res.status(200).json({
      success: true,
      communities,
    });
  } catch (error) {
    console.error('Error listing communities:', error);
    return res.status(500).json({ message: 'Internal error listing communities.' });
  }
};

// GET /api/communities/:id
exports.getCommunityById = async (req, res) => {
  try {
    const communityId = Number(req.params.id);
    const currentUserId = req.user?.id ? Number(req.user.id) : null;

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'Invalid community ID.' });
    }

    const community = await Community.findById(communityId, currentUserId);
    if (!community) {
      return res.status(404).json({ message: 'Community not found.' });
    }

    const members = await Community.findMembers(communityId);

    return res.status(200).json({
      success: true,
      community,
      members,
    });
  } catch (error) {
    console.error('Error fetching community:', error);
    return res.status(500).json({ message: 'Internal error fetching community.' });
  }
};

// POST /api/communities (qualquer utilizador autenticado: PLAYER ou STORE)
exports.createCommunity = async (req, res) => {
  try {
    const ownerId = Number(req.user.id);
    const { name, description, game_id, is_private } = req.body;

    if (typeof name !== 'string' || name.trim().length < 2) {
      return res.status(400).json({ message: 'The community name is required.' });
    }

    const parsedGameId =
      game_id === null || game_id === undefined || game_id === ''
        ? null
        : Number(game_id);

    if (parsedGameId !== null && (!Number.isInteger(parsedGameId) || parsedGameId <= 0)) {
      return res.status(400).json({ message: 'Invalid game_id.' });
    }

    const community = await Community.create({
      owner_id: ownerId,
      name,
      description,
      game_id: parsedGameId,
      is_private: is_private === true || Number(is_private) === 1 ? 1 : 0,
    });

    return res.status(201).json({
      success: true,
      community,
    });
  } catch (error) {
    console.error('Error creating community:', error);
    return res.status(500).json({ message: 'Internal error creating community.' });
  }
};

// POST /api/communities/:id/join
exports.joinCommunity = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.id);

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'Invalid community ID.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Community not found.' });
    }

    const added = await Community.addMember(communityId, userId, 'MEMBER');
    const updated = await Community.findById(communityId, userId);

    if (added > 0 && Number(community.owner_id) !== userId) {
      const [uRows] = await db.query('SELECT name FROM users WHERE id = ? LIMIT 1', [userId]);
      const memberName = uRows[0]?.name || 'A player';
      await Notification.create({
        userId: community.owner_id,
        typeId: Notification.TYPE.GENERAL,
        title: 'New community member',
        subtitle: `${memberName} joined "${community.name}".`,
        actionType: 'COMMUNITY_JOINED',
        referenceId: communityId,
      });
    }

    return res.status(200).json({
      success: true,
      community: updated,
    });
  } catch (error) {
    console.error('Error joining community:', error);
    return res.status(500).json({ message: 'Internal error joining community.' });
  }
};

// POST /api/communities/:id/leave
exports.leaveCommunity = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.id);

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'Invalid community ID.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Community not found.' });
    }

    if (Number(community.owner_id) === userId) {
      return res.status(400).json({
        message: "The creator can't leave their own community; they can delete it instead.",
      });
    }

    await Community.removeMember(communityId, userId);
    const updated = await Community.findById(communityId, userId);

    return res.status(200).json({
      success: true,
      community: updated,
    });
  } catch (error) {
    console.error('Error leaving community:', error);
    return res.status(500).json({ message: 'Internal error leaving community.' });
  }
};

// PUT /api/communities/:id (apenas o dono)
exports.updateCommunity = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.id);
    const { name, description, game_id, is_private } = req.body;

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'Invalid community ID.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Community not found.' });
    }

    if (Number(community.owner_id) !== userId) {
      return res.status(403).json({
        message: 'Only the creator can edit this community.',
      });
    }

    if (typeof name !== 'string' || name.trim().length < 2) {
      return res.status(400).json({ message: 'The community name is required.' });
    }

    const parsedGameId =
      game_id === null || game_id === undefined || game_id === ''
        ? null
        : Number(game_id);

    await Community.update(communityId, {
      name,
      description,
      game_id: parsedGameId,
      is_private: is_private === true || Number(is_private) === 1 ? 1 : 0,
    });

    const updated = await Community.findById(communityId, userId);

    return res.status(200).json({
      success: true,
      community: updated,
    });
  } catch (error) {
    console.error('Error updating community:', error);
    return res.status(500).json({ message: 'Internal error updating community.' });
  }
};

// POST /api/communities/:id/icon (apenas o dono; recebe ficheiro via Multer em `req.file`)
exports.uploadCommunityIcon = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.id);

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'Invalid community ID.' });
    }

    if (!req.file) {
      return res.status(400).json({ message: 'No image was uploaded.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Community not found.' });
    }

    if (Number(community.owner_id) !== userId) {
      return res.status(403).json({
        message: 'Only the creator can change the community image.',
      });
    }

    const oldIconUrl = community.icon_url;
    const relativeUrl = `/uploads/communities/${req.file.filename}`;

    await db.query(
      'UPDATE communities SET icon_url = ? WHERE id = ?',
      [relativeUrl, communityId]
    );

    // Remove o ficheiro antigo caso pertença à pasta de ícones das comunidades
    if (
      typeof oldIconUrl === 'string' &&
      oldIconUrl.startsWith('/uploads/communities/')
    ) {
      const oldDiskPath = path.join(__dirname, '../..', oldIconUrl);
      fs.promises.unlink(oldDiskPath).catch(() => {});
    }

    const updated = await Community.findById(communityId, userId);

    return res.status(200).json({
      success: true,
      message: 'Community image updated successfully.',
      icon_url: relativeUrl,
      community: updated,
    });
  } catch (error) {
    console.error('Error updating community image:', error);
    return res.status(500).json({
      message: 'Internal error saving the community image.',
    });
  }
};

// DELETE /api/communities/:id (apenas o dono)
exports.deleteCommunity = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.id);

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'Invalid community ID.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Community not found.' });
    }

    if (Number(community.owner_id) !== userId) {
      return res.status(403).json({
        message: 'Only the creator can delete this community.',
      });
    }

    await Community.delete(communityId);

    return res.status(200).json({
      success: true,
      deleted_id: communityId,
    });
  } catch (error) {
    console.error('Error deleting community:', error);
    return res.status(500).json({ message: 'Internal error deleting community.' });
  }
};

// GET /api/communities/:id/members
exports.getCommunityMembers = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.id);

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'Invalid community ID.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Community not found.' });
    }

    const members = await Community.findMembers(communityId);

    return res.status(200).json({
      success: true,
      members,
    });
  } catch (error) {
    console.error('Error listing community members:', error);
    return res
      .status(500)
      .json({ message: 'Internal error listing members.' });
  }
};

// DELETE /api/communities/:id/members/:memberId (apenas o criador)
exports.removeCommunityMember = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.id);
    const memberId = Number(req.params.memberId);

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'Invalid community ID.' });
    }
    if (!Number.isInteger(memberId) || memberId <= 0) {
      return res.status(400).json({ message: 'Invalid member ID.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Community not found.' });
    }

    if (Number(community.owner_id) !== userId) {
      return res.status(403).json({
        message: 'Only the creator can remove members from this community.',
      });
    }

    if (memberId === userId) {
      return res.status(400).json({
        message: "The creator can't be removed from their own community.",
      });
    }

    await Community.removeMember(communityId, memberId);
    const members = await Community.findMembers(communityId);
    const updated = await Community.findById(communityId, userId);

    return res.status(200).json({
      success: true,
      removed_user_id: memberId,
      members,
      community: updated,
    });
  } catch (error) {
    console.error('Error removing community member:', error);
    return res
      .status(500)
      .json({ message: 'Internal error removing community member.' });
  }
};