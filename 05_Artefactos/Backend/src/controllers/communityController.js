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
    console.error('Erro ao listar comunidades:', error);
    return res.status(500).json({ message: 'Erro interno ao listar comunidades.' });
  }
};

// GET /api/communities/:id
exports.getCommunityById = async (req, res) => {
  try {
    const communityId = Number(req.params.id);
    const currentUserId = req.user?.id ? Number(req.user.id) : null;

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'ID de comunidade inválido.' });
    }

    const community = await Community.findById(communityId, currentUserId);
    if (!community) {
      return res.status(404).json({ message: 'Comunidade não encontrada.' });
    }

    const members = await Community.findMembers(communityId);

    return res.status(200).json({
      success: true,
      community,
      members,
    });
  } catch (error) {
    console.error('Erro ao buscar comunidade:', error);
    return res.status(500).json({ message: 'Erro interno ao buscar comunidade.' });
  }
};

// POST /api/communities (qualquer utilizador autenticado: PLAYER ou STORE)
exports.createCommunity = async (req, res) => {
  try {
    const ownerId = Number(req.user.id);
    const { name, description, game_id, is_private } = req.body;

    if (typeof name !== 'string' || name.trim().length < 2) {
      return res.status(400).json({ message: 'O nome da comunidade é obrigatório.' });
    }

    const parsedGameId =
      game_id === null || game_id === undefined || game_id === ''
        ? null
        : Number(game_id);

    if (parsedGameId !== null && (!Number.isInteger(parsedGameId) || parsedGameId <= 0)) {
      return res.status(400).json({ message: 'game_id inválido.' });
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
    console.error('Erro ao criar comunidade:', error);
    return res.status(500).json({ message: 'Erro interno ao criar comunidade.' });
  }
};

// POST /api/communities/:id/join
exports.joinCommunity = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.id);

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'ID de comunidade inválido.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Comunidade não encontrada.' });
    }

    const added = await Community.addMember(communityId, userId, 'MEMBER');
    const updated = await Community.findById(communityId, userId);

    if (added > 0 && Number(community.owner_id) !== userId) {
      const [uRows] = await db.query('SELECT name FROM users WHERE id = ? LIMIT 1', [userId]);
      const memberName = uRows[0]?.name || 'Um jogador';
      await Notification.create({
        userId: community.owner_id,
        typeId: Notification.TYPE.GENERAL,
        title: 'Novo membro na comunidade',
        subtitle: `${memberName} entrou em "${community.name}".`,
        actionType: 'COMMUNITY_JOINED',
        referenceId: communityId,
      });
    }

    return res.status(200).json({
      success: true,
      community: updated,
    });
  } catch (error) {
    console.error('Erro ao entrar na comunidade:', error);
    return res.status(500).json({ message: 'Erro interno ao entrar na comunidade.' });
  }
};

// POST /api/communities/:id/leave
exports.leaveCommunity = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.id);

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'ID de comunidade inválido.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Comunidade não encontrada.' });
    }

    if (Number(community.owner_id) === userId) {
      return res.status(400).json({
        message: 'O criador não pode sair da própria comunidade; pode apagá-la.',
      });
    }

    await Community.removeMember(communityId, userId);
    const updated = await Community.findById(communityId, userId);

    return res.status(200).json({
      success: true,
      community: updated,
    });
  } catch (error) {
    console.error('Erro ao sair da comunidade:', error);
    return res.status(500).json({ message: 'Erro interno ao sair da comunidade.' });
  }
};

// PUT /api/communities/:id (apenas o dono)
exports.updateCommunity = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.id);
    const { name, description, game_id, is_private } = req.body;

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'ID de comunidade inválido.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Comunidade não encontrada.' });
    }

    if (Number(community.owner_id) !== userId) {
      return res.status(403).json({
        message: 'Apenas o criador pode editar esta comunidade.',
      });
    }

    if (typeof name !== 'string' || name.trim().length < 2) {
      return res.status(400).json({ message: 'O nome da comunidade é obrigatório.' });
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
    console.error('Erro ao atualizar comunidade:', error);
    return res.status(500).json({ message: 'Erro interno ao atualizar comunidade.' });
  }
};

// POST /api/communities/:id/icon (apenas o dono; recebe ficheiro via Multer em `req.file`)
exports.uploadCommunityIcon = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.id);

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'ID de comunidade inválido.' });
    }

    if (!req.file) {
      return res.status(400).json({ message: 'Nenhuma imagem enviada.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Comunidade não encontrada.' });
    }

    if (Number(community.owner_id) !== userId) {
      return res.status(403).json({
        message: 'Apenas o criador pode alterar a imagem da comunidade.',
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
      message: 'Imagem da comunidade atualizada com sucesso.',
      icon_url: relativeUrl,
      community: updated,
    });
  } catch (error) {
    console.error('Erro ao atualizar imagem da comunidade:', error);
    return res.status(500).json({
      message: 'Erro interno ao guardar a imagem da comunidade.',
    });
  }
};

// DELETE /api/communities/:id (apenas o dono)
exports.deleteCommunity = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.id);

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'ID de comunidade inválido.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Comunidade não encontrada.' });
    }

    if (Number(community.owner_id) !== userId) {
      return res.status(403).json({
        message: 'Apenas o criador pode apagar esta comunidade.',
      });
    }

    await Community.delete(communityId);

    return res.status(200).json({
      success: true,
      deleted_id: communityId,
    });
  } catch (error) {
    console.error('Erro ao apagar comunidade:', error);
    return res.status(500).json({ message: 'Erro interno ao apagar comunidade.' });
  }
};

// GET /api/communities/:id/members
exports.getCommunityMembers = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.id);

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'ID de comunidade inválido.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Comunidade não encontrada.' });
    }

    const members = await Community.findMembers(communityId);

    return res.status(200).json({
      success: true,
      members,
    });
  } catch (error) {
    console.error('Erro ao listar membros da comunidade:', error);
    return res
      .status(500)
      .json({ message: 'Erro interno ao listar membros.' });
  }
};

// DELETE /api/communities/:id/members/:memberId (apenas o criador)
exports.removeCommunityMember = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const communityId = Number(req.params.id);
    const memberId = Number(req.params.memberId);

    if (!Number.isInteger(communityId) || communityId <= 0) {
      return res.status(400).json({ message: 'ID de comunidade inválido.' });
    }
    if (!Number.isInteger(memberId) || memberId <= 0) {
      return res.status(400).json({ message: 'ID de membro inválido.' });
    }

    const community = await Community.findById(communityId, userId);
    if (!community) {
      return res.status(404).json({ message: 'Comunidade não encontrada.' });
    }

    if (Number(community.owner_id) !== userId) {
      return res.status(403).json({
        message: 'Apenas o criador pode retirar membros desta comunidade.',
      });
    }

    if (memberId === userId) {
      return res.status(400).json({
        message: 'O criador não pode ser retirado da própria comunidade.',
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
    console.error('Erro ao retirar membro da comunidade:', error);
    return res
      .status(500)
      .json({ message: 'Erro interno ao retirar membro da comunidade.' });
  }
};