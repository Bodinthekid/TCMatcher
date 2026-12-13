/**
 * Torneios: criar (casual ou oficial), listar, editar, apagar, inscrever-se,
 * terminar com classificações e ver participantes. Valida datas, vagas e taxas.
 */
const db = require('../config/data_base');
const Tournament = require('../models/Tournament');
const Notification = require('../models/Notification');

// ---------------------------------------------------------------------------
// Regras e limites
// ---------------------------------------------------------------------------

const STORE_ACCOUNT_TYPE_ID = 2;
const PLAYER_ACCOUNT_TYPE_ID = 1;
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
  return res.status(500).json({ success: false, message: 'Internal tournament error.' });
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
  if (Number.isNaN(date.getTime())) throw new HttpError(400, 'Invalid start date/time.');
  const now = Date.now();
  if (date.getTime() < now - START_TOLERANCE_MS) {
    throw new HttpError(400, 'The start date cannot be in the past.');
  }
  if (date.getTime() > now + MAX_DAYS_AHEAD * 24 * 3600 * 1000) {
    throw new HttpError(400, 'The start date cannot be more than one year from now.');
  }
  return date;
}

function parseText(raw, { field, max, min = 0, required = false }) {
  if (raw === undefined || raw === null) {
    if (required) throw new HttpError(400, `${field} is required.`);
    return null;
  }
  const value = String(raw).trim();
  if (required && value.length < Math.max(1, min)) {
    throw new HttpError(400, `${field} must have at least ${Math.max(1, min)} characters.`);
  }
  if (value.length > max) throw new HttpError(400, `${field} can have at most ${max} characters.`);
  return value.length ? value : null;
}

function parseSlots(raw, fallback) {
  if (raw === undefined || raw === null || raw === '') return fallback;
  const n = Number(raw);
  if (!Number.isInteger(n) || n < LIMITS.slotsMin || n > LIMITS.slotsMax) {
    throw new HttpError(400, `The number of slots must be between ${LIMITS.slotsMin} and ${LIMITS.slotsMax}.`);
  }
  return n;
}

function parseFee(raw) {
  if (raw === undefined || raw === null || raw === '') return 0;
  const n = Number(raw);
  if (!Number.isFinite(n) || n < 0 || n > LIMITS.feeMax) {
    throw new HttpError(400, `The entry fee must be between 0 and ${LIMITS.feeMax}.`);
  }
  return Math.round(n * 100) / 100;
}

function parseCoordinate(raw, limit) {
  if (raw === undefined || raw === null || raw === '') return null;
  const n = Number(raw);
  if (!Number.isFinite(n) || Math.abs(n) > limit) throw new HttpError(400, 'Invalid coordinates.');
  return n;
}

/** Carrega o torneio e garante que quem pede é o organizador. */
async function loadAsOrganizer(req) {
  const id = toPositiveInt(req.params.id);
  if (!id) throw new HttpError(400, 'Invalid tournament ID.');
  const existing = await Tournament.findById(id);
  if (!existing) throw new HttpError(404, 'Tournament not found.');
  if (Number(existing.organizer_id) !== Number(req.user.id)) {
    throw new HttpError(403, 'Only the organizer can do this.');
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
      throw new HttpError(400, 'Choose a valid game.');
    }

    const typeId = body.type_id === undefined ? DEFAULT_TYPE_ID : toPositiveInt(body.type_id);
    const type = typeId ? await Tournament.findType(typeId) : null;
    if (!type) throw new HttpError(400, 'Invalid tournament type.');
    if (Number(type.requires_store) === 1) {
      const accountType = await Tournament.findAccountTypeId(organizerId);
      if (accountType !== STORE_ACCOUNT_TYPE_ID) {
        throw new HttpError(403, 'Only store accounts can create official tournaments.');
      }
    }

    const result = await Tournament.create({
      organizer_id: organizerId,
      type_id: typeId,
      game_id: gameId,
      title: parseText(body.title, {
        field: 'The title',
        max: LIMITS.titleMax,
        min: LIMITS.titleMin,
        required: true,
      }),
      description: parseText(body.description, { field: 'The description', max: LIMITS.descriptionMax }),
      location_name: parseText(body.location_name, { field: 'The location', max: LIMITS.locationMax }),
      latitude: parseCoordinate(body.latitude, 90),
      longitude: parseCoordinate(body.longitude, 180),
      start_time: parseStartTime(body.start_time),
      max_slots: parseSlots(body.max_slots, LIMITS.slotsDefault),
      entry_fee: parseFee(body.entry_fee),
      is_private: body.is_private === true || Number(body.is_private) === 1,
    });

    return res.status(201).json({
      success: true,
      message: 'Tournament created successfully!',
      tournamentId: result.tournamentId,
      // O código de convite só vai para o organizador (quem criou)
      invite_token: result.invite_token,
    });
  } catch (error) {
    return sendError(res, error, 'Error creating tournament');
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
    return sendError(res, error, 'Error fetching tournaments');
  }
};

/** GET /api/tournaments/public — só públicos (sem códigos de convite). */
exports.getPublicTournaments = async (req, res) => {
  try {
    const rows = await Tournament.findVisibleFor(null);
    const tournaments = rows.map((t) => toApiTournament(t, null));
    return res.status(200).json({ success: true, count: tournaments.length, tournaments });
  } catch (error) {
    return sendError(res, error, 'Error fetching public tournaments');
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
    if (isFinished(existing)) throw new HttpError(409, 'A finished tournament can no longer be edited.');

    const body = req.body || {};
    const fields = {};
    if (body.title !== undefined) {
      fields.title = parseText(body.title, {
        field: 'The title',
        max: LIMITS.titleMax,
        min: LIMITS.titleMin,
        required: true,
      });
    }
    if (body.description !== undefined) {
      fields.description = parseText(body.description, { field: 'The description', max: LIMITS.descriptionMax });
    }
    if (body.location_name !== undefined) {
      fields.location_name = parseText(body.location_name, { field: 'The location', max: LIMITS.locationMax });
    }
    if (body.start_time !== undefined) {
      if (hasStarted(existing)) throw new HttpError(409, 'The tournament has already started: the date can no longer change.');
      fields.start_time = parseStartTime(body.start_time);
    }
    if (body.max_slots !== undefined) {
      const slots = parseSlots(body.max_slots, existing.max_slots);
      const registered = await Tournament.countParticipants(id);
      if (slots < registered) {
        throw new HttpError(400, `There are already ${registered} registered players: slots cannot be fewer than that.`);
      }
      fields.max_slots = slots;
    }

    if (!Object.keys(fields).length) {
      return res.status(200).json({ success: true, message: 'Nothing to update.' });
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
          title: 'Tournament updated',
          subtitle: `"${fields.title || existing.title}" changed its ${
            dateChanged && placeChanged ? 'date and location' : dateChanged ? 'date' : 'location'
          }. Check the details.`,
          actionType: 'TOURNAMENT_UPDATED',
          referenceId: id,
        }))
      );
    }

    return res.status(200).json({ success: true, message: 'Tournament updated successfully!' });
  } catch (error) {
    return sendError(res, error, 'Error updating tournament');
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
      throw new HttpError(409, "Finished tournaments stay in the players' history and cannot be deleted.");
    }

    const participantIds = await Tournament.findParticipantIds(id);
    await Tournament.delete(id);

    await Notification.createMany(
      participantIds
        .filter((uid) => uid !== Number(req.user.id))
        .map((uid) => ({
          userId: uid,
          typeId: Notification.TYPE.TOURNAMENT,
          title: 'Tournament cancelled',
          subtitle: `The organizer cancelled "${existing.title}".`,
          actionType: 'TOURNAMENT_CANCELLED',
          referenceId: null,
        }))
    );

    return res.status(200).json({ success: true, message: 'Tournament deleted successfully!' });
  } catch (error) {
    return sendError(res, error, 'Error deleting tournament');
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
    if (!id) throw new HttpError(400, 'Invalid tournament ID.');

    // Só jogadores se inscrevem (tournament_participants -> players)
    if ((await Tournament.findAccountTypeId(userId)) !== PLAYER_ACCOUNT_TYPE_ID) {
      throw new HttpError(403, 'Only player accounts can register for tournaments.');
    }

    // Torneio privado que o utilizador não pode ver = "não encontrado"
    if (!(await Tournament.canView(id, userId))) {
      throw new HttpError(404, 'Tournament not found.');
    }

    const outcome = await Tournament.join(id, userId);
    const messages = {
      not_found: [404, 'Tournament not found.'],
      finished: [409, 'This tournament has already ended.'],
      started: [409, 'This tournament has already started: registrations are closed.'],
      already_joined: [409, 'You are already registered for this tournament.'],
      full: [409, 'This tournament has no slots left.'],
    };
    if (messages[outcome.status]) throw new HttpError(...messages[outcome.status]);

    const organizerId = Number(outcome.tournament?.organizer_id);
    if (organizerId && organizerId !== userId) {
      const [uRows] = await db.query('SELECT name FROM users WHERE id = ? LIMIT 1', [userId]);
      const joinerName = uRows[0]?.name || 'A player';
      await Notification.create({
        userId: organizerId,
        typeId: Notification.TYPE.TOURNAMENT,
        title: 'New tournament registration',
        subtitle: `${joinerName} registered for "${outcome.tournament.title}".`,
        actionType: 'TOURNAMENT_JOINED',
        referenceId: id,
      });
    }

    return res.status(200).json({ success: true, message: 'Registered successfully!' });
  } catch (error) {
    if (error.code === 'ER_DUP_ENTRY' || error.errno === 1062) {
      return res.status(409).json({ success: false, message: 'You are already registered for this tournament.' });
    }
    return sendError(res, error, 'Error registering for tournament');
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
    if (isFinished(existing)) throw new HttpError(409, 'This tournament has already been finished.');
    if (!hasStarted(existing)) {
      throw new HttpError(409, 'You can only finish the tournament after its start time.');
    }

    const registered = await Tournament.countParticipants(id);
    const rawPlacements = Array.isArray(req.body?.placements) ? req.body.placements : [];
    if (!rawPlacements.length) throw new HttpError(400, 'Set at least the 1st place.');

    const seenUsers = new Set();
    const seenPlaces = new Set();
    const placements = [];
    for (const item of rawPlacements) {
      const uid = toPositiveInt(item?.user_id);
      const place = toPositiveInt(item?.placement);
      if (!uid || !place) throw new HttpError(400, 'Invalid placements.');
      if (place > registered) {
        throw new HttpError(400, `There are only ${registered} registered players: the last possible placement is #${registered}.`);
      }
      if (seenUsers.has(uid)) throw new HttpError(400, 'A player has two placements.');
      if (seenPlaces.has(place)) throw new HttpError(400, `Two players are in place #${place}.`);
      seenUsers.add(uid);
      seenPlaces.add(place);
      placements.push({ user_id: uid, placement: place });
    }

    const outcome = await Tournament.finishWithPlacements(id, placements);
    if (outcome.status === 'not_found') throw new HttpError(404, 'Tournament not found.');
    if (outcome.status === 'already_finished') throw new HttpError(409, 'This tournament has already been finished.');
    if (outcome.status === 'invalid_participant') {
      throw new HttpError(400, 'One of the selected players is not registered for this tournament.');
    }

    await Notification.createMany(
      placements.map((p) => ({
        userId: p.user_id,
        typeId: Notification.TYPE.TOURNAMENT,
        title: `Tournament finished: #${p.placement} place!`,
        subtitle: `You finished #${p.placement} in "${existing.title}". It now shows on your profile.`,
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
          title: 'How was the tournament?',
          subtitle: `Rate the store that organised "${existing.title}".`,
          actionType: 'RATE_STORE',
          referenceId: Number(existing.organizer_id),
        }))
      );
    }

    return res.status(200).json({ success: true, message: 'Tournament finished and placements saved!' });
  } catch (error) {
    return sendError(res, error, 'Error finishing tournament');
  }
};

// ---------------------------------------------------------------------------
// Participantes
// ---------------------------------------------------------------------------

/** GET /api/tournaments/:id/participants (sessão opcional; privados só para quem os pode ver). */
exports.getTournamentParticipants = async (req, res) => {
  try {
    const id = toPositiveInt(req.params.id);
    if (!id) throw new HttpError(400, 'Invalid tournament ID.');
    if (!(await Tournament.canView(id, req.user?.id))) {
      throw new HttpError(404, 'Tournament not found.');
    }
    const participants = await Tournament.findParticipants(id);
    return res.status(200).json({ success: true, count: participants.length, participants });
  } catch (error) {
    return sendError(res, error, 'Error fetching tournament participants');
  }
};

exports._internal = { parseStartTime, parseSlots, parseFee, parseText, toApiTournament, HttpError };
