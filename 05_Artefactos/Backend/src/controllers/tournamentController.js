const db = require('../config/data_base');
const Tournament = require('../models/Tournament');
const Notification = require('../models/Notification');

// ---------------------------------------------------------------------------
// Regras e limites
// ---------------------------------------------------------------------------

const STORE_ACCOUNT_TYPE_ID = 2;
const DEFAULT_TYPE_ID = 2; // CASUAL
const LIMITS = {
  titleMin: 3,
  titleMax: 150,
  descriptionMax: 2000,
  locationMax: 150,
  slotsMin: 2,
  slotsMax: 256,
  slotsDefault: 16,
  feeMax: 1000,
};
const START_TOLERANCE_MS = 5 * 60 * 1000; // aceita até 5 min no passado (relógios)
const MAX_DAYS_AHEAD = 365;

class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

function toPositiveInt(raw) {
  const n = Number(raw);
  return Number.isInteger(n) && n > 0 ? n : null;
}

function sendError(res, error, context) {
  if (error instanceof HttpError) {
    return res.status(error.status).json({ success: false, message: error.message });
  }
  console.error(`${context}:`, error);
  // Não devolve detalhes internos (error.message) ao app
  return res.status(500).json({ success: false, message: 'Erro interno nos torneios.' });
}

/** Remove o código de convite da resposta, exceto para o organizador. */
function toApiTournament(t, userId) {
  const { invite_token: inviteToken, ...rest } = t;
  const isOrganizer = Number(t.organizer_id) === Number(userId);
  return {
    ...rest,
    is_registered: Number(t.is_registered) === 1,
    ...(isOrganizer ? { invite_token: inviteToken ?? null } : {}),
  };
}

function parseStartTime(raw) {
  const date = new Date(raw);
  if (Number.isNaN(date.getTime())) throw new HttpError(400, 'Data/hora de início inválida.');
  const now = Date.now();
  if (date.getTime() < now - START_TOLERANCE_MS) {
    throw new HttpError(400, 'A data de início não pode estar no passado.');
  }
  if (date.getTime() > now + MAX_DAYS_AHEAD * 24 * 3600 * 1000) {
    throw new HttpError(400, 'A data de início não pode ser daqui a mais de um ano.');
  }
  return date;
}

function parseText(raw, { field, max, min = 0, required = false }) {
  if (raw === undefined || raw === null) {
    if (required) throw new HttpError(400, `${field} é obrigatório.`);
    return null;
  }
  const value = String(raw).trim();
  if (required && value.length < Math.max(1, min)) {
    throw new HttpError(400, `${field} tem de ter pelo menos ${Math.max(1, min)} carateres.`);
  }
  if (value.length > max) throw new HttpError(400, `${field} pode ter no máximo ${max} carateres.`);
  return value.length ? value : null;
}

function parseSlots(raw, fallback) {
  if (raw === undefined || raw === null || raw === '') return fallback;
  const n = Number(raw);
  if (!Number.isInteger(n) || n < LIMITS.slotsMin || n > LIMITS.slotsMax) {
    throw new HttpError(400, `O nº de vagas tem de estar entre ${LIMITS.slotsMin} e ${LIMITS.slotsMax}.`);
  }
  return n;
}

function parseFee(raw) {
  if (raw === undefined || raw === null || raw === '') return 0;
  const n = Number(raw);
  if (!Number.isFinite(n) || n < 0 || n > LIMITS.feeMax) {
    throw new HttpError(400, `A taxa de inscrição tem de estar entre 0 e ${LIMITS.feeMax}.`);
  }
  return Math.round(n * 100) / 100;
}

function parseCoordinate(raw, limit) {
  if (raw === undefined || raw === null || raw === '') return null;
  const n = Number(raw);
  if (!Number.isFinite(n) || Math.abs(n) > limit) throw new HttpError(400, 'Coordenadas inválidas.');
  return n;
}

/** Carrega o torneio e garante que quem pede é o organizador. */
async function loadAsOrganizer(req) {
  const id = toPositiveInt(req.params.id);
  if (!id) throw new HttpError(400, 'ID do torneio inválido.');
  const existing = await Tournament.findById(id);
  if (!existing) throw new HttpError(404, 'Torneio não encontrado.');
  if (Number(existing.organizer_id) !== Number(req.user.id)) {
    throw new HttpError(403, 'Apenas o organizador pode fazer isto.');
  }
  return { id, existing };
}

const isFinished = (t) => String(t.status || 'OPEN').toUpperCase() === 'FINISHED';
const hasStarted = (t) => new Date(t.start_time).getTime() <= Date.now();

// ---------------------------------------------------------------------------
// Criar
// ---------------------------------------------------------------------------

/**
 * POST /api/tournaments
 * Valida tudo no servidor: jogo existente, título, data futura, vagas (2–256),
 * taxa (0–1000). Torneios OFICIAIS (requires_store) só podem ser criados por lojas.
 */
exports.createTournament = async (req, res) => {
  try {
    const organizerId = Number(req.user.id);
    const body = req.body || {};

    const gameId = toPositiveInt(body.game_id);
    if (!gameId || !(await Tournament.gameExists(gameId))) {
      throw new HttpError(400, 'Escolhe um jogo válido.');
    }

    const typeId = body.type_id === undefined ? DEFAULT_TYPE_ID : toPositiveInt(body.type_id);
    const type = typeId ? await Tournament.findType(typeId) : null;
    if (!type) throw new HttpError(400, 'Tipo de torneio inválido.');
    if (Number(type.requires_store) === 1) {
      const accountType = await Tournament.findAccountTypeId(organizerId);
      if (accountType !== STORE_ACCOUNT_TYPE_ID) {
        throw new HttpError(403, 'Só contas de loja podem criar torneios oficiais.');
      }
    }

    const result = await Tournament.create({
      organizer_id: organizerId,
      type_id: typeId,
      game_id: gameId,
      title: parseText(body.title, {
        field: 'O título',
        max: LIMITS.titleMax,
        min: LIMITS.titleMin,
        required: true,
      }),
      description: parseText(body.description, { field: 'A descrição', max: LIMITS.descriptionMax }),
      location_name: parseText(body.location_name, { field: 'O local', max: LIMITS.locationMax }),
      latitude: parseCoordinate(body.latitude, 90),
      longitude: parseCoordinate(body.longitude, 180),
      start_time: parseStartTime(body.start_time),
      max_slots: parseSlots(body.max_slots, LIMITS.slotsDefault),
      entry_fee: parseFee(body.entry_fee),
      is_private: body.is_private === true || Number(body.is_private) === 1,
    });

    return res.status(201).json({
      success: true,
      message: 'Torneio criado com sucesso!',
      tournamentId: result.tournamentId,
      // O código de convite só vai para o organizador (quem criou)
      invite_token: result.invite_token,
    });
  } catch (error) {
    return sendError(res, error, 'Erro ao criar torneio');
  }
};

// ---------------------------------------------------------------------------
// Listar
// ---------------------------------------------------------------------------

/**
 * GET /api/tournaments  (sessão opcional)
 * Públicos para todos; privados só para o organizador, inscritos e conexões
 * do organizador. Nunca devolve o código de convite a outras pessoas.
 */
exports.getAllTournaments = async (req, res) => {
  try {
    const userId = req.user?.id ? Number(req.user.id) : null;
    const rows = await Tournament.findVisibleFor(userId);
    const tournaments = rows.map((t) => toApiTournament(t, userId));
    return res.status(200).json({ success: true, count: tournaments.length, tournaments });
  } catch (error) {
    return sendError(res, error, 'Erro ao buscar torneios');
  }
};

/** GET /api/tournaments/public — só públicos (sem códigos de convite). */
exports.getPublicTournaments = async (req, res) => {
  try {
    const rows = await Tournament.findVisibleFor(null);
    const tournaments = rows.map((t) => toApiTournament(t, null));
    return res.status(200).json({ success: true, count: tournaments.length, tournaments });
  } catch (error) {
    return sendError(res, error, 'Erro ao buscar torneios públicos');
  }
};

// ---------------------------------------------------------------------------
// Editar e apagar
// ---------------------------------------------------------------------------

/**
 * PUT /api/tournaments/:id
 * Body (tudo opcional): title, description, location_name, start_time, max_slots.
 * Não se edita um torneio terminado. Mudar data ou local avisa os inscritos.
 */
exports.updateTournament = async (req, res) => {
  try {
    const { id, existing } = await loadAsOrganizer(req);
    if (isFinished(existing)) throw new HttpError(409, 'Um torneio terminado já não pode ser editado.');

    const body = req.body || {};
    const fields = {};
    if (body.title !== undefined) {
      fields.title = parseText(body.title, {
        field: 'O título',
        max: LIMITS.titleMax,
        min: LIMITS.titleMin,
        required: true,
      });
    }
    if (body.description !== undefined) {
      fields.description = parseText(body.description, { field: 'A descrição', max: LIMITS.descriptionMax });
    }
    if (body.location_name !== undefined) {
      fields.location_name = parseText(body.location_name, { field: 'O local', max: LIMITS.locationMax });
    }
    if (body.start_time !== undefined) {
      if (hasStarted(existing)) throw new HttpError(409, 'O torneio já começou: a data já não pode mudar.');
      fields.start_time = parseStartTime(body.start_time);
    }
    if (body.max_slots !== undefined) {
      const slots = parseSlots(body.max_slots, existing.max_slots);
      const registered = await Tournament.countParticipants(id);
      if (slots < registered) {
        throw new HttpError(400, `Já há ${registered} inscritos: as vagas não podem ser menos do que isso.`);
      }
      fields.max_slots = slots;
    }

    if (!Object.keys(fields).length) {
      return res.status(200).json({ success: true, message: 'Nada para atualizar.' });
    }
    await Tournament.updateFields(id, fields);

    // Avisa os inscritos se a data ou o local mudaram
    const dateChanged =
      fields.start_time && new Date(existing.start_time).getTime() !== fields.start_time.getTime();
    const placeChanged =
      fields.location_name !== undefined && (fields.location_name || null) !== (existing.location_name || null);
    if (dateChanged || placeChanged) {
      const participantIds = await Tournament.findParticipantIds(id);
      await Notification.createMany(
        participantIds.map((uid) => ({
          userId: uid,
          typeId: Notification.TYPE.TOURNAMENT,
          title: 'Torneio alterado',
          subtitle: `"${fields.title || existing.title}" mudou de ${
            dateChanged && placeChanged ? 'data e local' : dateChanged ? 'data' : 'local'
          }. Confirma os detalhes.`,
          actionType: 'TOURNAMENT_UPDATED',
          referenceId: id,
        }))
      );
    }

    return res.status(200).json({ success: true, message: 'Torneio atualizado com sucesso!' });
  } catch (error) {
    return sendError(res, error, 'Erro ao atualizar torneio');
  }
};

/**
 * DELETE /api/tournaments/:id
 * Torneios terminados ficam no histórico (não se apagam). Os inscritos são avisados.
 */
exports.deleteTournament = async (req, res) => {
  try {
    const { id, existing } = await loadAsOrganizer(req);
    if (isFinished(existing)) {
      throw new HttpError(409, 'Torneios terminados ficam no histórico dos jogadores e não podem ser apagados.');
    }

    const participantIds = await Tournament.findParticipantIds(id);
    await Tournament.delete(id);

    await Notification.createMany(
      participantIds
        .filter((uid) => uid !== Number(req.user.id))
        .map((uid) => ({
          userId: uid,
          typeId: Notification.TYPE.TOURNAMENT,
          title: 'Torneio cancelado',
          subtitle: `O organizador cancelou "${existing.title}".`,
          actionType: 'TOURNAMENT_CANCELLED',
          referenceId: null,
        }))
    );

    return res.status(200).json({ success: true, message: 'Torneio apagado com sucesso!' });
  } catch (error) {
    return sendError(res, error, 'Erro ao apagar torneio');
  }
};

// ---------------------------------------------------------------------------
// Inscrição
// ---------------------------------------------------------------------------

/** POST /api/tournaments/:id/join — antes de começar, com vagas, se o puder ver. */
exports.joinTournament = async (req, res) => {
  try {
    const id = toPositiveInt(req.params.id);
    const userId = Number(req.user.id);
    if (!id) throw new HttpError(400, 'ID do torneio inválido.');

    // Torneio privado que o utilizador não pode ver = "não encontrado"
    if (!(await Tournament.canView(id, userId))) {
      throw new HttpError(404, 'Torneio não encontrado.');
    }

    const outcome = await Tournament.join(id, userId);
    const messages = {
      not_found: [404, 'Torneio não encontrado.'],
      finished: [409, 'Este torneio já terminou.'],
      started: [409, 'Este torneio já começou: as inscrições estão fechadas.'],
      already_joined: [409, 'Já estás inscrito neste torneio.'],
      full: [409, 'Este torneio já não tem vagas.'],
    };
    if (messages[outcome.status]) throw new HttpError(...messages[outcome.status]);

    const organizerId = Number(outcome.tournament?.organizer_id);
    if (organizerId && organizerId !== userId) {
      const [uRows] = await db.query('SELECT name FROM users WHERE id = ? LIMIT 1', [userId]);
      const joinerName = uRows[0]?.name || 'Um jogador';
      await Notification.create({
        userId: organizerId,
        typeId: Notification.TYPE.TOURNAMENT,
        title: 'Nova inscrição no torneio',
        subtitle: `${joinerName} inscreveu-se em "${outcome.tournament.title}".`,
        actionType: 'TOURNAMENT_JOINED',
        referenceId: id,
      });
    }

    return res.status(200).json({ success: true, message: 'Inscrição efetuada com sucesso!' });
  } catch (error) {
    if (error.code === 'ER_DUP_ENTRY' || error.errno === 1062) {
      return res.status(409).json({ success: false, message: 'Já estás inscrito neste torneio.' });
    }
    return sendError(res, error, 'Erro ao inscrever no torneio');
  }
};

// ---------------------------------------------------------------------------
// Terminar
// ---------------------------------------------------------------------------

/**
 * POST /api/tournaments/:id/finish
 * Body: { placements: [{ user_id, placement }, ...] }
 * Só o organizador, só depois de o torneio começar. Posições de 1 até ao nº de
 * inscritos, sem jogadores nem posições repetidos (pode classificar só o top N).
 */
exports.finishTournament = async (req, res) => {
  try {
    const { id, existing } = await loadAsOrganizer(req);
    if (isFinished(existing)) throw new HttpError(409, 'Este torneio já foi terminado.');
    if (!hasStarted(existing)) {
      throw new HttpError(409, 'Só podes terminar o torneio depois da hora de início.');
    }

    const registered = await Tournament.countParticipants(id);
    const rawPlacements = Array.isArray(req.body?.placements) ? req.body.placements : [];
    if (!rawPlacements.length) throw new HttpError(400, 'Indica pelo menos o 1º lugar.');

    const seenUsers = new Set();
    const seenPlaces = new Set();
    const placements = [];
    for (const item of rawPlacements) {
      const uid = toPositiveInt(item?.user_id);
      const place = toPositiveInt(item?.placement);
      if (!uid || !place) throw new HttpError(400, 'Posições inválidas.');
      if (place > registered) {
        throw new HttpError(400, `Só há ${registered} inscritos: a última posição possível é ${registered}º.`);
      }
      if (seenUsers.has(uid)) throw new HttpError(400, 'Há um jogador com duas posições.');
      if (seenPlaces.has(place)) throw new HttpError(400, `Há dois jogadores em ${place}º lugar.`);
      seenUsers.add(uid);
      seenPlaces.add(place);
      placements.push({ user_id: uid, placement: place });
    }

    const outcome = await Tournament.finishWithPlacements(id, placements);
    if (outcome.status === 'not_found') throw new HttpError(404, 'Torneio não encontrado.');
    if (outcome.status === 'already_finished') throw new HttpError(409, 'Este torneio já foi terminado.');
    if (outcome.status === 'invalid_participant') {
      throw new HttpError(400, 'Um dos jogadores selecionados não está inscrito neste torneio.');
    }

    await Notification.createMany(
      placements.map((p) => ({
        userId: p.user_id,
        typeId: Notification.TYPE.TOURNAMENT,
        title: `Torneio terminado: ${p.placement}º lugar!`,
        subtitle: `Ficaste em ${p.placement}º lugar em "${existing.title}". Já aparece no teu perfil.`,
        actionType: 'TOURNAMENT_FINISHED',
        referenceId: id,
      }))
    );

    // Torneio de uma loja: convida todos os participantes a avaliar a loja
    if ((await Tournament.findAccountTypeId(existing.organizer_id)) === STORE_ACCOUNT_TYPE_ID) {
      const participantIds = await Tournament.findParticipantIds(id);
      await Notification.createMany(
        participantIds.map((uid) => ({
          userId: uid,
          typeId: Notification.TYPE.REVIEW,
          title: 'Como foi o torneio?',
          subtitle: `Avalia a loja que organizou "${existing.title}".`,
          actionType: 'RATE_STORE',
          referenceId: Number(existing.organizer_id),
        }))
      );
    }

    return res.status(200).json({ success: true, message: 'Torneio terminado e classificações guardadas!' });
  } catch (error) {
    return sendError(res, error, 'Erro ao terminar torneio');
  }
};

// ---------------------------------------------------------------------------
// Participantes
// ---------------------------------------------------------------------------

/** GET /api/tournaments/:id/participants (sessão opcional; privados só para quem os pode ver). */
exports.getTournamentParticipants = async (req, res) => {
  try {
    const id = toPositiveInt(req.params.id);
    if (!id) throw new HttpError(400, 'ID do torneio inválido.');
    if (!(await Tournament.canView(id, req.user?.id))) {
      throw new HttpError(404, 'Torneio não encontrado.');
    }
    const participants = await Tournament.findParticipants(id);
    return res.status(200).json({ success: true, count: participants.length, participants });
  } catch (error) {
    return sendError(res, error, 'Erro ao buscar participantes do torneio');
  }
};

exports._internal = { parseStartTime, parseSlots, parseFee, parseText, toApiTournament, HttpError };
