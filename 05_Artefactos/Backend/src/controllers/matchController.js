/**
 * Partidas (matchmaking): criar desafio ou mesa por QR, aceitar/recusar, começar,
 * terminar, votar o resultado, avaliar adversários, cancelar, abandonar, revanche e
 * chat da mesa. Estados: PENDING -> IN_PROGRESS -> AWAITING_RESULTS -> CONFIRMED
 * (ou DISPUTED / UNCONFIRMED / CANCELLED). Operações sensíveis correm em transação.
 */
const Match = require('../models/Match');
const Notification = require('../models/Notification');
const { evaluateVotes } = require('../services/matchResult');
const { suggestStores } = require('../services/storeSuggestion');
const PlayerLocation = require('../models/PlayerLocation');
const { haversineMeters, roundedDistance } = require('../utils/geo');
const crypto = require('crypto');
const PlayerStats = require('../models/PlayerStats');

const { STATUS, PARTICIPANT, ORIGIN } = Match;

const MAX_CREATED_PER_HOUR = 10;
const MAX_PENDING_CREATED = 3;

class HttpError extends Error {
  constructor(status, message, code) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

function toPositiveInt(raw) {
  const n = Number(raw);
  return Number.isInteger(n) && n > 0 ? n : null;
}

function computeInviteExpiry(startTime, now = new Date()) {
  const plusMinutes = (min) => new Date(now.getTime() + min * 60 * 1000);
  const atLeastOneHour = (date) =>
    date.getTime() - now.getTime() < 3600 * 1000 ? plusMinutes(60) : date;

  switch (startTime) {
    case 'in30Min':
      return plusMinutes(90);
    case 'tonight': {
      const end = new Date(now);
      end.setHours(23, 59, 0, 0);
      return atLeastOneHour(end);
    }
    case 'thisWeekend': {
      const end = new Date(now);
      const daysToSunday = (7 - end.getDay()) % 7;
      end.setDate(end.getDate() + daysToSunday);
      end.setHours(23, 59, 0, 0);
      return atLeastOneHour(end);
    }
    case 'now':
    default:
      return plusMinutes(30);
  }
}

function parseCreateBody(body, currentUserId) {
  const formatId = toPositiveInt(body?.format_id);
  if (!formatId) throw new HttpError(400, 'Choose a format.');

  const rawInvited = Array.isArray(body?.invited_user_ids) ? body.invited_user_ids : [];
  const invitedIds = [...new Set(rawInvited.map(toPositiveInt).filter(Boolean))];
  if (invitedIds.length !== rawInvited.length) {
    throw new HttpError(400, 'Invalid player list.');
  }
  if (invitedIds.length === 0) throw new HttpError(400, 'Choose at least one player.');
  if (invitedIds.includes(currentUserId)) {
    throw new HttpError(400, "You can't invite yourself.");
  }

  const origin = String(body?.origin || 'CHALLENGE').toUpperCase();
  const originId = origin === 'SEARCH' ? ORIGIN.SEARCH : ORIGIN.CHALLENGE;
  const isCompetitive = String(body?.play_style || '').toLowerCase() === 'competitive';
  const startTime = ['now', 'in30Min', 'tonight', 'thisWeekend'].includes(body?.start_time)
    ? body.start_time
    : 'now';

  return { formatId, invitedIds, originId, isCompetitive, startTime };
}

function sendError(res, error, context) {
  if (error instanceof HttpError) {
    return res.status(error.status).json({ message: error.message, code: error.code });
  }
  if (error && error.code === 'ER_NO_SUCH_TABLE') {
    return res.status(503).json({
      message: 'Matchmaking unavailable: the tables have not been created (Base_Dados/create.sql and seed.sql).',
    });
  }
  console.error(`${context}:`, error);
  return res.status(500).json({ message: 'Internal match error.' });
}

async function inTransaction(work) {
  const conn = await Match.getConnection();
  try {
    await conn.beginTransaction();
    const result = await work(conn);
    await conn.commit();
    return result;
  } catch (error) {
    await conn.rollback();
    throw error;
  } finally {
    conn.release();
  }
}

/** Loja sugerida para a partida, com a distância (arredondada) até mim. */
function toApiStore(m, myLocation) {
  if (!m.suggested_store_id || !m.store_name) return null;
  const lat = Number(m.store_lat);
  const lon = Number(m.store_lon);
  return {
    id: m.suggested_store_id,
    name: m.store_name,
    address: m.store_address ?? null,
    city: m.store_city ?? null,
    lat,
    lon,
    distance_m: myLocation
      ? roundedDistance(haversineMeters(myLocation.lat, myLocation.lon, lat, lon))
      : null,
  };
}

function toApiMatch(m, currentUserId, myLocation = null) {
  const participants = (m.participants || []).map((p) => ({
    user_id: Number(p.user_id),
    name: p.name,
    username: p.username ?? null,
    avatar_url: p.avatar_url ?? null,
    status: p.status_code,
    is_creator: Number(p.user_id) === Number(m.created_by),
    is_me: Number(p.user_id) === Number(currentUserId),
    reported_winner_id: p.reported_winner_id ? Number(p.reported_winner_id) : null,
    reported_draw: Boolean(p.reported_draw),
    reported_at: p.reported_at ?? null,
  }));

  return {
    id: m.id,
    status: m.status_code,
    origin: m.origin_code,
    game: { id: m.game_id, name: m.game_name },
    format: {
      id: m.format_id,
      name: m.format_name,
      min_players: m.min_players,
      max_players: m.max_players,
    },
    is_competitive: Boolean(m.is_competitive),
    created_by: Number(m.created_by),
    is_creator: Number(m.created_by) === Number(currentUserId),
    my_status: m.my_status_id === PARTICIPANT.INVITED ? 'INVITED' : 'ACCEPTED',
    created_at: m.created_at,
    invite_expires_at: m.invite_expires_at,
    started_at: m.started_at,
    finished_at: m.finished_at ?? null,
    report_deadline_at: m.report_deadline_at ?? null,
    winner_id: m.winner_id ? Number(m.winner_id) : null,
    is_draw: Boolean(m.is_draw),
    rated_user_ids: m.rated_user_ids || [],
    suggested_store: toApiStore(m, myLocation),
    participants,
  };
}

exports.createMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const input = parseCreateBody(req.body, userId);

    const matchId = await inTransaction(async (conn) => {
      if (!(await Match.isPlayer(userId, conn))) {
        throw new HttpError(403, 'Only player accounts can create matches.');
      }

      const format = await Match.findFormatById(input.formatId, conn);
      if (!format) throw new HttpError(400, 'Invalid format.');

      const totalPlayers = input.invitedIds.length + 1;
      if (totalPlayers > format.max_players) {
        throw new HttpError(
          400,
          `${format.name} allows at most ${format.max_players} players.`
        );
      }

      if ((await Match.countPlayers(input.invitedIds, conn)) !== input.invitedIds.length) {
        throw new HttpError(400, 'One of the players does not exist.');
      }

      if ((await Match.countCreatedInLastHour(userId, conn)) >= MAX_CREATED_PER_HOUR) {
        throw new HttpError(429, 'You created too many matches in the last hour. Try again later.');
      }

      await Match.expireStale(conn);

      if ((await Match.countPendingCreatedBy(userId, conn)) >= MAX_PENDING_CREATED) {
        throw new HttpError(
          429,
          `You already have ${MAX_PENDING_CREATED} pending invites. Cancel one or wait for a reply.`
        );
      }

      if ((await Match.findUsersInProgress([userId], conn)).length) {
        throw new HttpError(409, 'You are already in a match in progress.', 'ALREADY_IN_MATCH');
      }

      const duplicated = await Match.findPendingWithUsers(userId, input.invitedIds, conn);
      if (duplicated.length) {
        throw new HttpError(
          409,
          'You already have a pending invite with this player.',
          'DUPLICATE_INVITE'
        );
      }

      const createdId = await Match.createWithParticipants(
        {
          gameId: format.game_id,
          formatId: format.id,
          originId: input.originId,
          createdBy: userId,
          isCompetitive: input.isCompetitive,
          inviteExpiresAt: computeInviteExpiry(input.startTime),
          invitedIds: input.invitedIds,
        },
        conn
      );

      const creatorName = await Match.findUserName(userId, conn);
      const isTable = input.invitedIds.length > 1;
      await Notification.createMany(
        input.invitedIds.map((targetId) => ({
          userId: targetId,
          typeId: Notification.TYPE.MATCH,
          title: isTable ? 'Table invite' : 'New match challenge',
          subtitle: `${creatorName} invited you to ${format.game_name} · ${format.name}`,
          actionType: 'MATCH_INVITE',
          referenceId: createdId,
        })),
        conn
      );

      return createdId;
    });

    return res.status(201).json({ success: true, match_id: matchId });
  } catch (error) {
    return sendError(res, error, 'Error creating match');
  }
};

exports.getMyActiveMatches = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    await Match.expireStale();
    await resolveExpiredReports();
    let matches = await Match.findActiveForUser(userId);

    // Sugere uma loja para as partidas que ainda não têm (não bloqueia a resposta se falhar)
    try {
      const before = matches.filter((m) => !m.suggested_store_id).map((m) => m.id);
      if (before.length && (await suggestStores(before)) > 0) {
        matches = await Match.findActiveForUser(userId);
      }
    } catch (error) {
      console.error('Error suggesting a store:', error.message);
    }
    const myLocation = await PlayerLocation.findByUserId(userId).catch(() => null);
    return res.status(200).json({
      success: true,
      matches: matches.map((m) => toApiMatch(m, userId, myLocation)),
    });
  } catch (error) {
    return sendError(res, error, 'Error listing active matches');
  }
};

exports.getMatchById = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);
    await resolveExpiredReports();
    const match = await Match.findByIdForUser(matchId, userId);
    if (!match) throw new HttpError(404, 'Match not found.');
    return res.status(200).json({
      success: true,
      match: toApiMatch(match, userId),
    });
  } catch (error) {
    return sendError(res, error, 'Error fetching match');
  }
};

async function loadForAction(conn, matchId, userId) {
  await Match.expireStale(conn);
  const match = await Match.lockMatch(matchId, conn);
  if (!match) throw new HttpError(404, 'Match not found.');

  const participants = await Match.findParticipants(matchId, conn);
  const me = participants.find((p) => Number(p.user_id) === Number(userId));
  if (!me) throw new HttpError(404, 'Match not found.');

  const accepted = participants.filter((p) => p.status_id === PARTICIPANT.ACCEPTED);
  const invited = participants.filter((p) => p.status_id === PARTICIPANT.INVITED);
  return { match, participants, me, accepted, invited };
}

function matchIdFrom(req) {
  const id = toPositiveInt(req.params.id);
  if (!id) throw new HttpError(400, 'Invalid match ID.');
  return id;
}

exports.acceptMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);

    await inTransaction(async (conn) => {
      const { match, me, accepted } = await loadForAction(conn, matchId, userId);
      if (match.status_id !== STATUS.PENDING) {
        throw new HttpError(409, 'This invite is no longer active.', 'NOT_PENDING');
      }
      if (me.status_id === PARTICIPANT.ACCEPTED) return;
      if (me.status_id !== PARTICIPANT.INVITED) {
        throw new HttpError(409, 'You already declined this invite.');
      }
      if (accepted.length >= match.max_players) {
        throw new HttpError(409, 'The table is already full.', 'TABLE_FULL');
      }
      await Match.setParticipantStatus(matchId, userId, PARTICIPANT.ACCEPTED, conn);

      await Notification.create(
        {
          userId: match.created_by,
          typeId: Notification.TYPE.MATCH,
          title: 'Invite accepted',
          subtitle: `${me.name} accepted the ${match.game_name} · ${match.format_name} match.`,
          actionType: 'MATCH_ACCEPTED',
          referenceId: matchId,
        },
        conn
      );
    });

    return res.status(200).json({ success: true });
  } catch (error) {
    return sendError(res, error, 'Error accepting match');
  }
};

exports.declineMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);

    const cancelled = await inTransaction(async (conn) => {
      const { match, me, accepted, invited } = await loadForAction(conn, matchId, userId);
      if (match.status_id !== STATUS.PENDING) {
        throw new HttpError(409, 'You can only leave before the match starts.', 'NOT_PENDING');
      }
      if (Number(match.created_by) === userId) {
        throw new HttpError(400, 'You created this match: use "Cancel".');
      }
      if (![PARTICIPANT.INVITED, PARTICIPANT.ACCEPTED].includes(me.status_id)) return false;

      const wasInvited = me.status_id === PARTICIPANT.INVITED;
      const nextStatus = wasInvited ? PARTICIPANT.DECLINED : PARTICIPANT.LEFT;
      await Match.setParticipantStatus(matchId, userId, nextStatus, conn);

      await Notification.create(
        {
          userId: match.created_by,
          typeId: Notification.TYPE.MATCH,
          title: wasInvited ? 'Invite declined' : 'Player left the table',
          subtitle: `${me.name} ${wasInvited ? 'declined' : 'left'} ${match.game_name} · ${match.format_name}.`,
          actionType: 'MATCH_DECLINED',
          referenceId: matchId,
        },
        conn
      );

      const stillPossible = accepted.length + invited.length - 1;
      if (stillPossible < match.min_players) {
        await Match.setMatchStatus(matchId, STATUS.CANCELLED, conn);
        return true;
      }
      return false;
    });

    return res.status(200).json({ success: true, match_cancelled: cancelled });
  } catch (error) {
    return sendError(res, error, 'Error declining match');
  }
};

exports.startMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);

    await inTransaction(async (conn) => {
      const { match, accepted } = await loadForAction(conn, matchId, userId);
      if (Number(match.created_by) !== userId) {
        throw new HttpError(403, 'Only the match creator can start it.');
      }
      if (match.status_id !== STATUS.PENDING) {
        throw new HttpError(409, 'This match is no longer waiting for players.', 'NOT_PENDING');
      }
      if (accepted.length < match.min_players) {
        throw new HttpError(
          409,
          `Not enough players: at least ${match.min_players} are needed.`,
          'NOT_ENOUGH_PLAYERS'
        );
      }

      const busy = await Match.findUsersInProgress(
        accepted.map((p) => p.user_id),
        conn
      );
      if (busy.length) {
        throw new HttpError(
          409,
          'One of the players is already in another match in progress.',
          'PLAYER_BUSY'
        );
      }

      await Match.dropUnansweredInvites(matchId, conn);
      await Match.setMatchStatus(matchId, STATUS.IN_PROGRESS, conn);

      const others = accepted.filter((p) => Number(p.user_id) !== userId);
      await Notification.createMany(
        others.map((p) => ({
          userId: p.user_id,
          typeId: Notification.TYPE.MATCH,
          title: 'Match started!',
          subtitle: `Your ${match.game_name} · ${match.format_name} match has started.`,
          actionType: 'MATCH_STARTED',
          referenceId: matchId,
        })),
        conn
      );
    });

    return res.status(200).json({ success: true });
  } catch (error) {
    return sendError(res, error, 'Error starting match');
  }
};

/**
 * POST /api/matches/:id/finish
 * Qualquer participante aceite pode terminar uma partida IN_PROGRESS.
 * Muda para AWAITING_RESULTS e notifica TODOS os participantes para confirmarem o vencedor.
 */
exports.finishMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);

    await inTransaction(async (conn) => {
      const { match, me, accepted } = await loadForAction(conn, matchId, userId);
      if (me.status_id !== PARTICIPANT.ACCEPTED) {
        throw new HttpError(403, 'Only match participants can finish it.');
      }
      if (match.status_id !== STATUS.IN_PROGRESS) {
        throw new HttpError(409, 'You can only finish a match in progress.', 'NOT_IN_PROGRESS');
      }

      await Match.setMatchStatus(matchId, STATUS.AWAITING_RESULTS, conn);

      await Notification.createMany(
        accepted.map((p) => ({
          userId: p.user_id,
          typeId: Notification.TYPE.MATCH,
          title: 'Confirm the match winner',
          subtitle: `${match.game_name} · ${match.format_name} has ended. Tap to confirm the winner.`,
          actionType: 'CONFIRM_MATCH',
          referenceId: matchId,
        })),
        conn
      );
    });

    const updated = await Match.findByIdForUser(matchId, userId);
    return res.status(200).json({
      success: true,
      match: updated ? toApiMatch(updated, userId) : null,
    });
  } catch (error) {
    return sendError(res, error, 'Error finishing match');
  }
};

/**
 * Aplica o resultado da votação (ver services/matchResult.js) e avisa os jogadores.
 * Devolve o estado final da partida: CONFIRMED, DISPUTED, AWAITING_RESULTS ou UNCONFIRMED.
 */
async function applyOutcome(conn, match, acceptedVotes, result) {
  const matchId = match.id;
  const acceptedIds = acceptedVotes.map((p) => Number(p.user_id));
  const label = `${match.game_name} · ${match.format_name}`;

  if (result.outcome === 'CONFIRMED') {
    await Match.confirmMatchResult(
      matchId,
      { winnerId: result.winnerId, isDraw: result.isDraw, participantIds: acceptedIds },
      conn
    );
    for (const uid of acceptedIds) {
      await PlayerStats.syncWeeklyStats(uid, conn);
    }
    const winnerName = result.isDraw
      ? 'Draw'
      : (acceptedVotes.find((p) => Number(p.user_id) === result.winnerId)?.name || 'Winner');
    await Notification.createMany(
      acceptedIds.map((uid) => ({
        userId: uid,
        typeId: Notification.TYPE.MATCH,
        title: 'Result confirmed! Rate your opponent',
        subtitle: result.isDraw
          ? `${label} ended in a draw. Tap to rate.`
          : `Winner: ${winnerName} (${label}). Tap to rate.`,
        actionType: 'RATE_MATCH',
        referenceId: matchId,
      })),
      conn
    );
    return 'CONFIRMED';
  }

  if (result.outcome === 'DISPUTED') {
    // Só avisa na primeira vez que entra em disputa (evita notificações repetidas)
    if (match.status_id !== STATUS.DISPUTED) {
      await Match.setStatusOnly(matchId, STATUS.DISPUTED, conn);
      await Notification.createMany(
        acceptedIds.map((uid) => ({
          userId: uid,
          typeId: Notification.TYPE.MATCH,
          title: 'Result disputed',
          subtitle: `The votes in ${label} did not match. Please confirm again.`,
          actionType: 'CONFIRM_MATCH',
          referenceId: matchId,
        })),
        conn
      );
    }
    return 'DISPUTED';
  }

  if (result.outcome === 'UNCONFIRMED') {
    await Match.setMatchStatus(matchId, STATUS.UNCONFIRMED, conn);
    await Notification.createMany(
      acceptedIds.map((uid) => ({
        userId: uid,
        typeId: Notification.TYPE.MATCH,
        title: 'Result not confirmed',
        subtitle: `${label}: the 24 h deadline ended without agreement. The match does not count towards stats.`,
        actionType: 'MATCH_UNCONFIRMED',
        referenceId: matchId,
      })),
      conn
    );
    return 'UNCONFIRMED';
  }

  // WAITING: se estava em disputa e os votos voltaram a coincidir, sai da disputa
  if (match.status_id === STATUS.DISPUTED) {
    await Match.setStatusOnly(matchId, STATUS.AWAITING_RESULTS, conn);
  }
  return 'AWAITING_RESULTS';
}

/**
 * Fecha as partidas cujo prazo de 24 h para o resultado já passou:
 * no Commander pode ainda confirmar por maioria; senão fica UNCONFIRMED.
 * Corre ao listar partidas e periodicamente (ver server.js).
 */
async function resolveExpiredReports() {
  const ids = await Match.findPastReportDeadline();
  for (const matchId of ids) {
    try {
      await inTransaction(async (conn) => {
        const match = await Match.lockMatch(matchId, conn);
        if (!match || ![STATUS.AWAITING_RESULTS, STATUS.DISPUTED].includes(match.status_id)) {
          return;
        }
        const participants = await Match.findParticipants(matchId, conn);
        const acceptedVotes = participants.filter((p) => p.status_id === PARTICIPANT.ACCEPTED);
        const result = evaluateVotes(acceptedVotes, {
          isOneVsOne: match.max_players <= 2,
          deadlinePassed: true,
        });
        await applyOutcome(conn, match, acceptedVotes, result);
      });
    } catch (error) {
      console.error(`Error closing the deadline for match ${matchId}:`, error.message);
    }
  }
}
exports.resolveExpiredReports = resolveExpiredReports;

/**
 * POST /api/matches/:id/report
 * Body: { winner_id: number | null, is_draw: boolean }
 * Cada participante vota no vencedor (ou empate). Regras em services/matchResult.js:
 * 1x1 confirma quando os dois concordam; multiplayer confirma por maioria sem conflito;
 * votos diferentes => DISPUTED; depois de 24 h sem acordo => UNCONFIRMED.
 * Ao confirmar, as estatísticas são recalculadas e todos são convidados a avaliar.
 */
exports.reportResult = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);
    const isDraw = req.body?.is_draw === true;
    const winnerId = isDraw ? null : toPositiveInt(req.body?.winner_id);

    if (!isDraw && !winnerId) {
      throw new HttpError(400, 'Select the winner or mark it as a draw.');
    }

    const outcome = await inTransaction(async (conn) => {
      const { match, me, accepted } = await loadForAction(conn, matchId, userId);
      if (me.status_id !== PARTICIPANT.ACCEPTED) {
        throw new HttpError(403, 'Only participants can confirm the result.');
      }
      if (![STATUS.AWAITING_RESULTS, STATUS.DISPUTED].includes(match.status_id)) {
        throw new HttpError(409, 'This match is not waiting for confirmation.', 'NOT_AWAITING');
      }

      const acceptedIds = accepted.map((p) => Number(p.user_id));
      if (!isDraw && !acceptedIds.includes(winnerId)) {
        throw new HttpError(400, 'The chosen winner did not play in this match.');
      }

      if (Number(match.deadline_passed) === 1) {
        throw new HttpError(
          409,
          'The 24 h deadline to confirm the result has passed.',
          'DEADLINE_PASSED'
        );
      }

      await Match.setParticipantReport(matchId, userId, { winnerId, isDraw }, conn);

      // Re-lê os votos de todos os participantes aceites e aplica as regras
      const refreshed = await Match.findParticipants(matchId, conn);
      const acceptedVotes = refreshed.filter((p) => p.status_id === PARTICIPANT.ACCEPTED);
      const result = evaluateVotes(acceptedVotes, { isOneVsOne: match.max_players <= 2 });
      return { matchStatus: await applyOutcome(conn, match, acceptedVotes, result) };
    });

    const updated = await Match.findByIdForUser(matchId, userId);
    return res.status(200).json({
      success: true,
      match_status: outcome.matchStatus,
      match: updated ? toApiMatch(updated, userId) : null,
    });
  } catch (error) {
    return sendError(res, error, 'Error confirming result');
  }
};

/**
 * POST /api/matches/:id/rate
 * Body: { rated_id, stars (0-5), comment } OU { ratings: [{ rated_id, stars, comment }] }
 */
exports.rateMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);

    const rawList = Array.isArray(req.body?.ratings)
      ? req.body.ratings
      : [
          {
            rated_id: req.body?.rated_id,
            stars: req.body?.stars,
            comment: req.body?.comment,
          },
        ];

    if (!rawList.length) {
      throw new HttpError(400, 'Send at least one rating.');
    }

    const parsedRatings = rawList.map((item) => {
      const ratedId = toPositiveInt(item?.rated_id);
      const stars = Number(item?.stars);
      const comment = typeof item?.comment === 'string' ? item.comment.trim() : '';
      if (!ratedId || ratedId === userId) {
        throw new HttpError(400, 'Invalid opponent to rate.');
      }
      if (!Number.isInteger(stars) || stars < 0 || stars > 5) {
        throw new HttpError(400, 'The rating must be between 0 and 5 stars.');
      }
      if (comment.length > 300) {
        throw new HttpError(400, 'The comment cannot exceed 300 characters.');
      }
      return { ratedId, stars, comment };
    });

    await inTransaction(async (conn) => {
      const { match, me, accepted } = await loadForAction(conn, matchId, userId);
      if (me.status_id !== PARTICIPANT.ACCEPTED) {
        throw new HttpError(403, 'Only participants can rate this match.');
      }
      if (match.status_id !== STATUS.CONFIRMED) {
        throw new HttpError(409, 'You can only rate after the result is confirmed.');
      }

      const acceptedIds = new Set(accepted.map((p) => Number(p.user_id)));
      for (const r of parsedRatings) {
        if (!acceptedIds.has(r.ratedId)) {
          throw new HttpError(400, 'The rated player did not play in this match.');
        }
        await Match.upsertRating(
          {
            matchId,
            raterId: userId,
            ratedId: r.ratedId,
            stars: r.stars,
            comment: r.comment,
          },
          conn
        );

        await Notification.create(
          {
            userId: r.ratedId,
            typeId: Notification.TYPE.REVIEW,
            title: `${me.name} rated you (${r.stars}/5 ★)`,
            subtitle: r.comment
              ? r.comment
              : `New rating after ${match.game_name} · ${match.format_name}.`,
            actionType: 'NEW_REVIEW',
            referenceId: matchId,
          },
          conn
        );
      }
    });

    return res.status(200).json({ success: true });
  } catch (error) {
    return sendError(res, error, 'Error rating opponent');
  }
};

exports.cancelMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);

    await inTransaction(async (conn) => {
      const { match, me, accepted, invited } = await loadForAction(conn, matchId, userId);
      if (Number(match.created_by) !== userId) {
        throw new HttpError(403, 'Only the match creator can cancel it.');
      }
      if (me.status_id !== PARTICIPANT.ACCEPTED) {
        throw new HttpError(403, 'You already left this match.');
      }
      if (![STATUS.PENDING, STATUS.IN_PROGRESS].includes(match.status_id)) {
        throw new HttpError(409, 'This match has already ended.', 'NOT_ACTIVE');
      }
      await Match.setMatchStatus(matchId, STATUS.CANCELLED, conn);

      const others = [...accepted, ...invited].filter((p) => Number(p.user_id) !== userId);
      await Notification.createMany(
        others.map((p) => ({
          userId: p.user_id,
          typeId: Notification.TYPE.MATCH,
          title: 'Match cancelled',
          subtitle: `${me.name} cancelled ${match.game_name} · ${match.format_name}.`,
          actionType: 'MATCH_CANCELLED',
          referenceId: matchId,
        })),
        conn
      );
    });

    return res.status(200).json({ success: true });
  } catch (error) {
    return sendError(res, error, 'Error cancelling match');
  }
};

// ---------------------------------------------------------------------------
// Abandonar (desistência)
// ---------------------------------------------------------------------------

/**
 * POST /api/matches/:id/abandon
 * Desistência durante a partida ou durante a votação do resultado.
 * Quem abandona fica com DERROTA (conta sempre para as estatísticas).
 *  - 1x1 (ou se só sobrar 1 jogador): o outro fica logo com a vitória.
 *  - Multiplayer: a mesa continua sem ele; os votos que lhe davam a vitória
 *    são anulados e, se já estavam a votar, as regras normais voltam a ser aplicadas.
 * Antes de a partida começar usa-se "decline" (sair) ou "cancel" (quem criou).
 */
exports.abandonMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);

    const matchStatus = await inTransaction(async (conn) => {
      const { match, me, accepted } = await loadForAction(conn, matchId, userId);
      if (me.status_id !== PARTICIPANT.ACCEPTED) {
        throw new HttpError(403, 'You are no longer in this match.');
      }
      if (![STATUS.IN_PROGRESS, STATUS.AWAITING_RESULTS, STATUS.DISPUTED].includes(match.status_id)) {
        throw new HttpError(
          409,
          'You can only abandon a match in progress or awaiting the result.',
          'NOT_ABANDONABLE'
        );
      }

      await Match.markAbandoned(matchId, userId, conn);
      await Match.clearVotesFor(matchId, userId, conn);
      await PlayerStats.syncWeeklyStats(userId, conn);

      const remaining = accepted.filter((p) => Number(p.user_id) !== userId);
      const label = `${match.game_name} · ${match.format_name}`;

      await Notification.createMany(
        remaining.map((p) => ({
          userId: p.user_id,
          typeId: Notification.TYPE.MATCH,
          title: `${me.name} abandoned the match`,
          subtitle:
            remaining.length <= 1
              ? `${label}: the win is yours.`
              : `${label}: the table continues without ${me.name}.`,
          actionType: 'MATCH_ABANDONED',
          referenceId: matchId,
        })),
        conn
      );

      // Só sobrou 1 jogador: ganha por desistência
      if (remaining.length <= 1) {
        const remainingIds = remaining.map((p) => Number(p.user_id));
        await Match.confirmMatchResult(
          matchId,
          { winnerId: remainingIds[0] ?? null, isDraw: false, participantIds: remainingIds },
          conn
        );
        for (const uid of remainingIds) {
          await PlayerStats.syncWeeklyStats(uid, conn);
        }
        return 'CONFIRMED';
      }

      // Mesa continua: se já estavam a votar, recalcula com quem ficou
      if (match.status_id === STATUS.IN_PROGRESS) return 'IN_PROGRESS';
      const refreshed = await Match.findParticipants(matchId, conn);
      const acceptedVotes = refreshed.filter((p) => p.status_id === PARTICIPANT.ACCEPTED);
      const result = evaluateVotes(acceptedVotes, { isOneVsOne: match.max_players <= 2 });
      return applyOutcome(conn, match, acceptedVotes, result);
    });

    return res.status(200).json({ success: true, match_status: matchStatus });
  } catch (error) {
    return sendError(res, error, 'Error abandoning match');
  }
};

// ---------------------------------------------------------------------------
// QR code
// ---------------------------------------------------------------------------

const QR_TOKEN_TTL_MS = 2 * 60 * 1000; // cada QR vale 2 minutos
const QR_PREFIX = 'tcmatcher:join:';

const hashToken = (token) => crypto.createHash('sha256').update(token).digest('hex');

/** Gera um código novo para a partida (só o hash fica na base de dados). */
async function issueJoinToken(matchId, conn) {
  const token = crypto.randomBytes(24).toString('base64url');
  const expiresAt = new Date(Date.now() + QR_TOKEN_TTL_MS);
  await Match.setJoinToken(matchId, hashToken(token), expiresAt, conn);
  return { token, qr_payload: `${QR_PREFIX}${token}`, expires_at: expiresAt };
}

/**
 * POST /api/matches/qr
 * Body: { format_id, play_style: 'casual'|'competitive' }
 * Cria uma partida "presencial": quem cria mostra o QR e os outros leem-no.
 */
exports.createQrMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const formatId = toPositiveInt(req.body?.format_id);
    if (!formatId) throw new HttpError(400, 'Choose a format.');
    const isCompetitive = String(req.body?.play_style || '').toLowerCase() === 'competitive';

    const result = await inTransaction(async (conn) => {
      if (!(await Match.isPlayer(userId, conn))) {
        throw new HttpError(403, 'Only player accounts can create matches.');
      }
      const format = await Match.findFormatById(formatId, conn);
      if (!format) throw new HttpError(400, 'Invalid format.');

      if ((await Match.countCreatedInLastHour(userId, conn)) >= MAX_CREATED_PER_HOUR) {
        throw new HttpError(429, 'You created too many matches in the last hour. Try again later.');
      }
      await Match.expireStale(conn);
      if ((await Match.countPendingCreatedBy(userId, conn)) >= MAX_PENDING_CREATED) {
        throw new HttpError(
          429,
          `You already have ${MAX_PENDING_CREATED} pending matches. Cancel one before creating another.`
        );
      }
      if ((await Match.findUsersInProgress([userId], conn)).length) {
        throw new HttpError(409, 'You are already in a match in progress.', 'ALREADY_IN_MATCH');
      }

      const matchId = await Match.createWithParticipants(
        {
          gameId: format.game_id,
          formatId: format.id,
          originId: ORIGIN.QR_CODE,
          createdBy: userId,
          isCompetitive,
          inviteExpiresAt: computeInviteExpiry('now'),
          invitedIds: [],
        },
        conn
      );
      return { matchId, ...(await issueJoinToken(matchId, conn)) };
    });

    return res.status(201).json({ success: true, match_id: result.matchId, ...result });
  } catch (error) {
    return sendError(res, error, 'Error creating match by QR');
  }
};

/**
 * POST /api/matches/:id/qr-token
 * Novo QR para uma partida à espera que eu criei (o anterior deixa de valer).
 * Serve para partidas criadas por QR e também para começar um desafio aceite
 * quando os jogadores se encontram.
 */
exports.refreshQrToken = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);
    const result = await inTransaction(async (conn) => {
      const { match } = await loadForAction(conn, matchId, userId);
      if (Number(match.created_by) !== userId) {
        throw new HttpError(403, 'Only the match creator can show the QR code.');
      }
      if (match.status_id !== STATUS.PENDING) {
        throw new HttpError(409, 'This match is no longer waiting for players.', 'NOT_PENDING');
      }
      return issueJoinToken(matchId, conn);
    });
    return res.status(200).json({ success: true, match_id: matchId, ...result });
  } catch (error) {
    return sendError(res, error, 'Error generating QR code');
  }
};

/**
 * POST /api/matches/join-qr   Body: { token }  (ou o texto completo do QR)
 * Entra na partida já como aceite. Num 1x1, a partida começa logo.
 */
exports.joinByQr = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const raw = String(req.body?.token || '').trim();
    const token = raw.startsWith(QR_PREFIX) ? raw.slice(QR_PREFIX.length) : raw;
    if (!/^[A-Za-z0-9_-]{20,64}$/.test(token)) {
      throw new HttpError(400, 'This QR code is not for a TCMatcher match.', 'INVALID_QR');
    }

    const outcome = await inTransaction(async (conn) => {
      if (!(await Match.isPlayer(userId, conn))) {
        throw new HttpError(403, 'Only player accounts can join matches.');
      }
      await Match.expireStale(conn);
      const match = await Match.lockByJoinToken(hashToken(token), conn);
      if (!match || match.status_id !== STATUS.PENDING) {
        throw new HttpError(404, 'Match not found or already started.', 'QR_NOT_FOUND');
      }
      if (Number(match.token_valid) !== 1) {
        throw new HttpError(410, 'This QR code has expired. Ask for a new one.', 'QR_EXPIRED');
      }
      if (Number(match.created_by) === userId) {
        throw new HttpError(400, 'This is your own QR code.');
      }
      if ((await Match.findUsersInProgress([userId], conn)).length) {
        throw new HttpError(409, 'You are already in a match in progress.', 'ALREADY_IN_MATCH');
      }

      const participants = await Match.findParticipants(match.id, conn);
      const me = participants.find((p) => Number(p.user_id) === userId);
      const accepted = participants.filter((p) => p.status_id === PARTICIPANT.ACCEPTED);
      const alreadyIn = me && me.status_id === PARTICIPANT.ACCEPTED;
      if (!alreadyIn && accepted.length >= match.max_players) {
        throw new HttpError(409, 'The table is already full.', 'TABLE_FULL');
      }
      if (!alreadyIn) await Match.upsertAcceptedParticipant(match.id, userId, conn);

      // 1x1: os dois estão presentes => começa já
      const acceptedNow = alreadyIn ? accepted.length : accepted.length + 1;
      if (match.max_players <= 2 && acceptedNow >= 2) {
        await Match.dropUnansweredInvites(match.id, conn);
        await Match.setMatchStatus(match.id, STATUS.IN_PROGRESS, conn);
        await Match.clearJoinToken(match.id, conn);
        return { matchId: match.id, started: true };
      }
      return { matchId: match.id, started: false };
    });

    return res.status(200).json({
      success: true,
      match_id: outcome.matchId,
      started: outcome.started,
    });
  } catch (error) {
    return sendError(res, error, 'Error joining by QR');
  }
};

// ---------------------------------------------------------------------------
// Revanche
// ---------------------------------------------------------------------------

/**
 * POST /api/matches/:id/rematch
 * Até 24 h depois de uma partida terminar (confirmada ou não), cria outra com
 * o mesmo jogo, formato e estilo e convida os mesmos jogadores.
 */
exports.rematch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);

    const newId = await inTransaction(async (conn) => {
      const { match, me, accepted } = await loadForAction(conn, matchId, userId);
      if (me.status_id !== PARTICIPANT.ACCEPTED) {
        throw new HttpError(403, 'Only players of this match can request a rematch.');
      }
      if (![STATUS.CONFIRMED, STATUS.UNCONFIRMED].includes(match.status_id)) {
        throw new HttpError(409, 'You can only request a rematch after the match ends.');
      }
      if (Number(match.resolved_recently) !== 1) {
        throw new HttpError(409, 'Rematches are only available within the next 24 h.', 'TOO_LATE');
      }

      const opponents = accepted.map((p) => Number(p.user_id)).filter((id) => id !== userId);
      if (!opponents.length) throw new HttpError(400, 'There are no players to invite.');

      if ((await Match.countCreatedInLastHour(userId, conn)) >= MAX_CREATED_PER_HOUR) {
        throw new HttpError(429, 'You created too many matches in the last hour. Try again later.');
      }
      await Match.expireStale(conn);
      if ((await Match.countPendingCreatedBy(userId, conn)) >= MAX_PENDING_CREATED) {
        throw new HttpError(
          429,
          `You already have ${MAX_PENDING_CREATED} pending invites. Cancel one or wait for a reply.`
        );
      }
      if ((await Match.findUsersInProgress([userId], conn)).length) {
        throw new HttpError(409, 'You are already in a match in progress.', 'ALREADY_IN_MATCH');
      }
      if ((await Match.findPendingWithUsers(userId, opponents, conn)).length) {
        throw new HttpError(409, 'You already have a pending invite with these players.', 'DUPLICATE_INVITE');
      }

      const createdId = await Match.createWithParticipants(
        {
          gameId: match.game_id,
          formatId: match.format_id,
          originId: ORIGIN.REMATCH,
          createdBy: userId,
          isCompetitive: Boolean(match.is_competitive),
          inviteExpiresAt: computeInviteExpiry('now'),
          invitedIds: opponents,
          rematchOfId: matchId,
        },
        conn
      );

      await Notification.createMany(
        opponents.map((targetId) => ({
          userId: targetId,
          typeId: Notification.TYPE.MATCH,
          title: 'Rematch request',
          subtitle: `${me.name} wants a rematch in ${match.game_name} · ${match.format_name}`,
          actionType: 'MATCH_INVITE',
          referenceId: createdId,
        })),
        conn
      );
      return createdId;
    });

    return res.status(201).json({ success: true, match_id: newId });
  } catch (error) {
    return sendError(res, error, 'Error creating rematch');
  }
};

const MAX_CHAT_MESSAGE_LENGTH = 1000;

exports.getChatMessages = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);
    const access = await Match.findChatAccess(matchId, userId);
    if (!access) throw new HttpError(404, 'Match not found.');
    if (!access.canRead) {
      throw new HttpError(403, 'Only players who accepted the match can see the table chat.');
    }

    const afterId = toPositiveInt(req.query.after_id) ?? 0;
    const messages = await Match.findChatMessages(matchId, afterId);
    return res.status(200).json({
      success: true,
      can_send: access.canSend,
      messages: messages.map((m) => ({ ...m, is_me: m.sender_id === userId })),
    });
  } catch (error) {
    return sendError(res, error, 'Error reading the table chat');
  }
};

exports.sendChatMessage = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);
    const content = typeof req.body?.content === 'string' ? req.body.content.trim() : '';
    if (!content) throw new HttpError(400, 'The message cannot be empty.');
    if (content.length > MAX_CHAT_MESSAGE_LENGTH) {
      throw new HttpError(400, `Maximum of ${MAX_CHAT_MESSAGE_LENGTH} characters.`);
    }

    const access = await Match.findChatAccess(matchId, userId);
    if (!access) throw new HttpError(404, 'Match not found.');
    if (!access.canSend) {
      throw new HttpError(403, 'This table chat is closed.', 'CHAT_CLOSED');
    }

    const id = await Match.createChatMessage({ matchId, senderId: userId, content });
    return res.status(201).json({ success: true, id });
  } catch (error) {
    return sendError(res, error, 'Error sending message in the table chat');
  }
};

exports._internal = { computeInviteExpiry, parseCreateBody, HttpError };
