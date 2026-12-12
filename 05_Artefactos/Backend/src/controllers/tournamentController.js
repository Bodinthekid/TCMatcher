const Tournament = require('../models/Tournament');

function toPositiveInt(raw) {
  const n = Number(raw);
  return Number.isInteger(n) && n > 0 ? n : null;
}

exports.createTournament = async (req, res) => {
  try {
    const organizer_id = Number(req.user.id);
    const {
      type_id = 2,
      game_id,
      title,
      description,
      location_name,
      latitude,
      longitude,
      start_time,
      max_slots,
      entry_fee,
      is_private,
    } = req.body;

    if (!game_id || typeof title !== 'string' || !title.trim() || !start_time) {
      return res.status(400).json({
        success: false,
        message: 'Jogo, título e data de início são obrigatórios.',
      });
    }

    const parsedStartTime = new Date(start_time);
    if (Number.isNaN(parsedStartTime.getTime())) {
      return res.status(400).json({
        success: false,
        message: 'Data/hora de início inválida.',
      });
    }

    const result = await Tournament.create({
      organizer_id,
      type_id,
      game_id,
      title: title.trim(),
      description,
      location_name,
      latitude,
      longitude,
      start_time: parsedStartTime,
      max_slots,
      entry_fee,
      is_private,
    });

    return res.status(201).json({
      success: true,
      message: 'Torneio criado com sucesso!',
      tournamentId: result.tournamentId,
      invite_token: result.invite_token,
    });
  } catch (error) {
    console.error('Erro ao criar torneio:', error);
    return res.status(500).json({
      success: false,
      message: 'Erro interno ao criar torneio.',
      error: error.message,
    });
  }
};

exports.getAllTournaments = async (req, res) => {
  try {
    const tournaments = await Tournament.findAll();
    return res.status(200).json({ success: true, count: tournaments.length, tournaments });
  } catch (error) {
    console.error('Erro ao buscar todos os torneios:', error);
    return res.status(500).json({ message: 'Erro ao buscar todos os torneios.' });
  }
};

exports.getPublicTournaments = async (req, res) => {
  try {
    const tournaments = await Tournament.findAllPublic();
    return res.status(200).json({ success: true, count: tournaments.length, tournaments });
  } catch (error) {
    console.error('Erro ao buscar torneios públicos:', error);
    return res.status(500).json({ message: 'Erro ao buscar torneios públicos.' });
  }
};

exports.getPrivateTournaments = async (req, res) => {
  try {
    const tournaments = await Tournament.findAllPrivate();
    return res.status(200).json({ success: true, count: tournaments.length, tournaments });
  } catch (error) {
    console.error('Erro ao buscar torneios privados:', error);
    return res.status(500).json({ message: 'Erro ao buscar torneios privados.' });
  }
};

exports.updateTournament = async (req, res) => {
  try {
    const id = toPositiveInt(req.params.id);
    if (!id) {
      return res.status(400).json({ success: false, message: 'ID do torneio inválido.' });
    }

    const existing = await Tournament.findById(id);
    if (!existing) {
      return res.status(404).json({ success: false, message: 'Torneio não encontrado para atualizar.' });
    }

    if (Number(existing.organizer_id) !== Number(req.user.id)) {
      return res.status(403).json({
        success: false,
        message: 'Apenas o organizador pode editar este torneio.',
      });
    }

    const { title, description, location_name } = req.body;
    const cleanTitle = typeof title === 'string' && title.trim() ? title.trim() : existing.title;

    await Tournament.update(id, {
      title: cleanTitle,
      description: description !== undefined ? description : existing.description,
      location_name: location_name !== undefined ? location_name : existing.location_name,
    });

    return res.status(200).json({ success: true, message: 'Torneio atualizado com sucesso!' });
  } catch (error) {
    console.error('Erro ao atualizar torneio:', error);
    return res.status(500).json({
      success: false,
      message: 'Erro interno ao atualizar torneio.',
      error: error.message,
    });
  }
};

exports.deleteTournament = async (req, res) => {
  try {
    const id = toPositiveInt(req.params.id);
    if (!id) {
      return res.status(400).json({ success: false, message: 'ID do torneio inválido.' });
    }

    const existing = await Tournament.findById(id);
    if (!existing) {
      return res.status(404).json({ success: false, message: 'Torneio não encontrado para apagar.' });
    }

    if (Number(existing.organizer_id) !== Number(req.user.id)) {
      return res.status(403).json({
        success: false,
        message: 'Apenas o organizador pode apagar este torneio.',
      });
    }

    await Tournament.delete(id);
    return res.status(200).json({ success: true, message: 'Torneio apagado com sucesso!' });
  } catch (error) {
    console.error('Erro ao apagar torneio:', error);
    return res.status(500).json({
      success: false,
      message: 'Erro interno ao apagar torneio.',
      error: error.message,
    });
  }
};

exports.joinTournament = async (req, res) => {
  try {
    const id = toPositiveInt(req.params.id);
    const userId = Number(req.user.id);

    if (!id) {
      return res.status(400).json({ success: false, message: 'ID do torneio inválido.' });
    }

    const status = await Tournament.join(id, userId);

    if (status === 'not_found') {
      return res.status(404).json({ success: false, message: 'Torneio não encontrado.' });
    }
    if (status === 'already_joined') {
      return res.status(409).json({
        success: false,
        message: 'You are already registered for this tournament.',
      });
    }
    if (status === 'full') {
      return res.status(409).json({
        success: false,
        message: 'Este torneio já atingiu o limite máximo de participantes.',
      });
    }

    return res.status(200).json({ success: true, message: 'Inscrição efetuada com sucesso!' });
  } catch (error) {
    console.error('Erro ao juntar-se ao torneio:', error);
    if (error.code === 'ER_DUP_ENTRY' || error.errno === 1062) {
      return res.status(409).json({
        success: false,
        message: 'You are already registered for this tournament.',
      });
    }
    return res.status(500).json({
      success: false,
      message: 'Erro interno ao processar inscrição.',
      error: error.message,
    });
  }
};

exports.getTournamentParticipants = async (req, res) => {
  try {
    const id = toPositiveInt(req.params.id);
    if (!id) {
      return res.status(400).json({
        success: false,
        message: 'ID do torneio inválido.',
      });
    }

    const participants = await Tournament.findParticipants(id);

    return res.status(200).json({
      success: true,
      count: participants.length,
      participants,
    });
  } catch (error) {
    console.error('Erro ao buscar participantes do torneio:', error);
    return res.status(500).json({
      success: false,
      message: 'Erro interno ao buscar participantes do torneio.',
      error: error.message,
    });
  }
};
