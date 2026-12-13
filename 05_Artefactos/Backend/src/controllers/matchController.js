const Match = require('../models/Match');
const Notification = require('../models/Notification');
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
  if (!formatId) throw new HttpError(400, 'Escolhe um formato.');

  const rawInvited = Array.isArray(body?.invited_user_ids) ? body.invited_user_ids : [];
  const invitedIds = [...new Set(rawInvited.map(toPositiveInt).filter(Boolean))];
  if (invitedIds.length !== rawInvited.length) {
    throw new HttpError(400, 'Lista de jogadores inválida.');
  }
  if (invitedIds.length === 0) throw new HttpError(400, 'Escolhe pelo menos um jogador.');
  if (invitedIds.includes(currentUserId)) {
    throw new HttpError(400, 'Não te podes convidar a ti próprio.');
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
      message: 'Matchmaking indisponível: falta criar as tabelas (Base_Dados/create.sql e seed.sql).',
    });
  }
  console.error(`${context}:`, error);
  return res.status(500).json({ message: 'Erro interno nas partidas.' });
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

function toApiMatch(m, currentUserId) {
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
    participants,
  };
}

exports.createMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const input = parseCreateBody(req.body, userId);

    const matchId = await inTransaction(async (conn) => {
      if (!(await Match.isPlayer(userId, conn))) {
        throw new HttpError(403, 'Só contas de jogador podem criar partidas.');
      }

      const format = await Match.findFormatById(input.formatId, conn);
      if (!format) throw new HttpError(400, 'Formato inválido.');

      const totalPlayers = input.invitedIds.length + 1;
      if (totalPlayers > format.max_players) {
        throw new HttpError(
          400,
          `${format.name} permite no máximo ${format.max_players} jogadores.`
        );
      }

      if ((await Match.countPlayers(input.invitedIds, conn)) !== input.invitedIds.length) {
        throw new HttpError(400, 'Algum dos jogadores não existe.');
      }

      if ((await Match.countCreatedInLastHour(userId, conn)) >= MAX_CREATED_PER_HOUR) {
        throw new HttpError(429, 'Criaste demasiadas partidas na última hora. Tenta mais tarde.');
      }

      await Match.expireStale(conn);

      if ((await Match.countPendingCreatedBy(userId, conn)) >= MAX_PENDING_CREATED) {
        throw new HttpError(
          429,
          `Já tens ${MAX_PENDING_CREATED} convites à espera. Cancela um ou espera que respondam.`
        );
      }

      if ((await Match.findUsersInProgress([userId], conn)).length) {
        throw new HttpError(409, 'Já estás numa partida em andamento.', 'ALREADY_IN_MATCH');
      }

      const duplicated = await Match.findPendingWithUsers(userId, input.invitedIds, conn);
      if (duplicated.length) {
        throw new HttpError(
          409,
          'Já tens um convite pendente com este jogador.',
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
          title: isTable ? 'Convite para mesa' : 'Novo desafio de partida',
          subtitle: `${creatorName} convidou-te para ${format.game_name} · ${format.name}`,
          actionType: 'MATCH_INVITE',
          referenceId: createdId,
        })),
        conn
      );

      return createdId;
    });

    return res.status(201).json({ success: true, match_id: matchId });
  } catch (error) {
    return sendError(res, error, 'Erro ao criar partida');
  }
};

exports.getMyActiveMatches = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    await Match.expireStale();
    const matches = await Match.findActiveForUser(userId);
    return res.status(200).json({
      success: true,
      matches: matches.map((m) => toApiMatch(m, userId)),
    });
  } catch (error) {
    return sendError(res, error, 'Erro ao listar partidas ativas');
  }
};

exports.getMatchById = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);
    const match = await Match.findByIdForUser(matchId, userId);
    if (!match) throw new HttpError(404, 'Partida não encontrada.');
    return res.status(200).json({
      success: true,
      match: toApiMatch(match, userId),
    });
  } catch (error) {
    return sendError(res, error, 'Erro ao obter partida');
  }
};

async function loadForAction(conn, matchId, userId) {
  await Match.expireStale(conn);
  const match = await Match.lockMatch(matchId, conn);
  if (!match) throw new HttpError(404, 'Partida não encontrada.');

  const participants = await Match.findParticipants(matchId, conn);
  const me = participants.find((p) => Number(p.user_id) === Number(userId));
  if (!me) throw new HttpError(404, 'Partida não encontrada.');

  const accepted = participants.filter((p) => p.status_id === PARTICIPANT.ACCEPTED);
  const invited = participants.filter((p) => p.status_id === PARTICIPANT.INVITED);
  return { match, participants, me, accepted, invited };
}

function matchIdFrom(req) {
  const id = toPositiveInt(req.params.id);
  if (!id) throw new HttpError(400, 'ID de partida inválido.');
  return id;
}

exports.acceptMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);

    await inTransaction(async (conn) => {
      const { match, me, accepted } = await loadForAction(conn, matchId, userId);
      if (match.status_id !== STATUS.PENDING) {
        throw new HttpError(409, 'Este convite já não está ativo.', 'NOT_PENDING');
      }
      if (me.status_id === PARTICIPANT.ACCEPTED) return;
      if (me.status_id !== PARTICIPANT.INVITED) {
        throw new HttpError(409, 'Já recusaste este convite.');
      }
      if (accepted.length >= match.max_players) {
        throw new HttpError(409, 'A mesa já está cheia.', 'TABLE_FULL');
      }
      await Match.setParticipantStatus(matchId, userId, PARTICIPANT.ACCEPTED, conn);

      await Notification.create(
        {
          userId: match.created_by,
          typeId: Notification.TYPE.MATCH,
          title: 'Convite aceite',
          subtitle: `${me.name} aceitou a partida de ${match.game_name} · ${match.format_name}.`,
          actionType: 'MATCH_ACCEPTED',
          referenceId: matchId,
        },
        conn
      );
    });

    return res.status(200).json({ success: true });
  } catch (error) {
    return sendError(res, error, 'Erro ao aceitar partida');
  }
};

exports.declineMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);

    const cancelled = await inTransaction(async (conn) => {
      const { match, me, accepted, invited } = await loadForAction(conn, matchId, userId);
      if (match.status_id !== STATUS.PENDING) {
        throw new HttpError(409, 'Só podes sair antes de a partida começar.', 'NOT_PENDING');
      }
      if (Number(match.created_by) === userId) {
        throw new HttpError(400, 'Criaste esta partida: usa "Cancel".');
      }
      if (![PARTICIPANT.INVITED, PARTICIPANT.ACCEPTED].includes(me.status_id)) return false;

      const wasInvited = me.status_id === PARTICIPANT.INVITED;
      const nextStatus = wasInvited ? PARTICIPANT.DECLINED : PARTICIPANT.LEFT;
      await Match.setParticipantStatus(matchId, userId, nextStatus, conn);

      await Notification.create(
        {
          userId: match.created_by,
          typeId: Notification.TYPE.MATCH,
          title: wasInvited ? 'Convite recusado' : 'Jogador saiu da mesa',
          subtitle: `${me.name} ${wasInvited ? 'recusou' : 'saiu de'} ${match.game_name} · ${match.format_name}.`,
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
    return sendError(res, error, 'Erro ao recusar partida');
  }
};

exports.startMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);

    await inTransaction(async (conn) => {
      const { match, accepted } = await loadForAction(conn, matchId, userId);
      if (Number(match.created_by) !== userId) {
        throw new HttpError(403, 'Só quem criou a partida a pode começar.');
      }
      if (match.status_id !== STATUS.PENDING) {
        throw new HttpError(409, 'Esta partida já não está à espera de jogadores.', 'NOT_PENDING');
      }
      if (accepted.length < match.min_players) {
        throw new HttpError(
          409,
          `Faltam jogadores: são precisos pelo menos ${match.min_players}.`,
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
          'Um dos jogadores já está noutra partida em andamento.',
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
          title: 'Partida iniciada!',
          subtitle: `A tua partida de ${match.game_name} · ${match.format_name} começou.`,
          actionType: 'MATCH_STARTED',
          referenceId: matchId,
        })),
        conn
      );
    });

    return res.status(200).json({ success: true });
  } catch (error) {
    return sendError(res, error, 'Erro ao começar partida');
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
        throw new HttpError(403, 'Só participantes da partida a podem terminar.');
      }
      if (match.status_id !== STATUS.IN_PROGRESS) {
        throw new HttpError(409, 'Só podes terminar uma partida em andamento.', 'NOT_IN_PROGRESS');
      }

      await Match.setMatchStatus(matchId, STATUS.AWAITING_RESULTS, conn);

      await Notification.createMany(
        accepted.map((p) => ({
          userId: p.user_id,
          typeId: Notification.TYPE.MATCH,
          title: 'Confirma o vencedor da partida',
          subtitle: `${match.game_name} · ${match.format_name} terminou. Toca para confirmar o vencedor.`,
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
    return sendError(res, error, 'Erro ao terminar partida');
  }
};

/**
 * POST /api/matches/:id/report
 * Body: { winner_id: number | null, is_draw: boolean }
 * Cada participante confirma o vencedor (ou empate). Se TODOS confirmarem o mesmo
 * resultado, a partida fica CONFIRMED, as estatísticas semanais são recalculadas e
 * persistidas no perfil, e todos recebem notificação para avaliar os oponentes.
 */
exports.reportResult = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);
    const isDraw = req.body?.is_draw === true;
    const winnerId = isDraw ? null : toPositiveInt(req.body?.winner_id);

    if (!isDraw && !winnerId) {
      throw new HttpError(400, 'Seleciona o vencedor ou marca como empate.');
    }

    const outcome = await inTransaction(async (conn) => {
      const { match, me, accepted } = await loadForAction(conn, matchId, userId);
      if (me.status_id !== PARTICIPANT.ACCEPTED) {
        throw new HttpError(403, 'Só participantes podem confirmar o resultado.');
      }
      if (![STATUS.AWAITING_RESULTS, STATUS.DISPUTED].includes(match.status_id)) {
        throw new HttpError(409, 'Esta partida não está à espera de confirmação.', 'NOT_AWAITING');
      }

      const acceptedIds = accepted.map((p) => Number(p.user_id));
      if (!isDraw && !acceptedIds.includes(winnerId)) {
        throw new HttpError(400, 'O vencedor escolhido não participou nesta partida.');
      }

      await Match.setParticipantReport(matchId, userId, { winnerId, isDraw }, conn);

      // Re-lê os votos de todos os participantes aceites
      const refreshed = await Match.findParticipants(matchId, conn);
      const acceptedVotes = refreshed.filter((p) => p.status_id === PARTICIPANT.ACCEPTED);
      const allVoted = acceptedVotes.every((p) => p.reported_at !== null);

      if (!allVoted) {
        return { matchStatus: 'AWAITING_RESULTS' };
      }

      const voteKeys = new Set(
        acceptedVotes.map((p) =>
          p.reported_draw ? 'DRAW' : `W:${Number(p.reported_winner_id)}`
        )
      );

      if (voteKeys.size === 1) {
        const agreedDraw = Boolean(acceptedVotes[0].reported_draw);
        const agreedWinnerId = agreedDraw ? null : Number(acceptedVotes[0].reported_winner_id);

        await Match.confirmMatchResult(
          matchId,
          { winnerId: agreedWinnerId, isDraw: agreedDraw, participantIds: acceptedIds },
          conn
        );

        // Atualiza e persiste permanentemente as estatísticas semanais de cada jogador
        for (const uid of acceptedIds) {
          await PlayerStats.syncWeeklyStats(uid, conn);
        }

        const winnerName = agreedDraw
          ? 'Empate'
          : (acceptedVotes.find((p) => Number(p.user_id) === agreedWinnerId)?.name || 'Vencedor');

        await Notification.createMany(
          acceptedIds.map((uid) => ({
            userId: uid,
            typeId: Notification.TYPE.MATCH,
            title: 'Resultado confirmado! Avalia o teu oponente',
            subtitle: agreedDraw
              ? `${match.game_name} · ${match.format_name} terminou empatada. Toca para avaliar.`
              : `Vencedor: ${winnerName} (${match.game_name} · ${match.format_name}). Toca para avaliar.`,
            actionType: 'RATE_MATCH',
            referenceId: matchId,
          })),
          conn
        );

        return { matchStatus: 'CONFIRMED' };
      }

      // Desacordo entre votos -> DISPUTED
      await Match.setMatchStatus(matchId, STATUS.DISPUTED, conn);
      await Notification.createMany(
        acceptedIds.map((uid) => ({
          userId: uid,
          typeId: Notification.TYPE.MATCH,
          title: 'Resultado em disputa',
          subtitle: `Os votos em ${match.game_name} · ${match.format_name} não coincidiram. Confirma novamente.`,
          actionType: 'CONFIRM_MATCH',
          referenceId: matchId,
        })),
        conn
      );

      return { matchStatus: 'DISPUTED' };
    });

    const updated = await Match.findByIdForUser(matchId, userId);
    return res.status(200).json({
      success: true,
      match_status: outcome.matchStatus,
      match: updated ? toApiMatch(updated, userId) : null,
    });
  } catch (error) {
    return sendError(res, error, 'Erro ao confirmar resultado');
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
      throw new HttpError(400, 'Envia pelo menos uma avaliação.');
    }

    const parsedRatings = rawList.map((item) => {
      const ratedId = toPositiveInt(item?.rated_id);
      const stars = Number(item?.stars);
      const comment = typeof item?.comment === 'string' ? item.comment.trim() : '';
      if (!ratedId || ratedId === userId) {
        throw new HttpError(400, 'Oponente inválido para avaliação.');
      }
      if (!Number.isInteger(stars) || stars < 0 || stars > 5) {
        throw new HttpError(400, 'A avaliação deve ser entre 0 e 5 estrelas.');
      }
      if (comment.length > 300) {
        throw new HttpError(400, 'O comentário não pode exceder 300 carateres.');
      }
      return { ratedId, stars, comment };
    });

    await inTransaction(async (conn) => {
      const { match, me, accepted } = await loadForAction(conn, matchId, userId);
      if (me.status_id !== PARTICIPANT.ACCEPTED) {
        throw new HttpError(403, 'Só participantes podem avaliar esta partida.');
      }
      if (match.status_id !== STATUS.CONFIRMED) {
        throw new HttpError(409, 'Só podes avaliar após o resultado ser confirmado.');
      }

      const acceptedIds = new Set(accepted.map((p) => Number(p.user_id)));
      for (const r of parsedRatings) {
        if (!acceptedIds.has(r.ratedId)) {
          throw new HttpError(400, 'O jogador avaliado não participou nesta partida.');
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
            title: `${me.name} avaliou-te (${r.stars}/5 ★)`,
            subtitle: r.comment
              ? r.comment
              : `Nova avaliação após ${match.game_name} · ${match.format_name}.`,
            actionType: 'NEW_REVIEW',
            referenceId: matchId,
          },
          conn
        );
      }
    });

    return res.status(200).json({ success: true });
  } catch (error) {
    return sendError(res, error, 'Erro ao avaliar oponente');
  }
};

exports.cancelMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);

    await inTransaction(async (conn) => {
      const { match, me, accepted, invited } = await loadForAction(conn, matchId, userId);
      if (Number(match.created_by) !== userId) {
        throw new HttpError(403, 'Só quem criou a partida a pode cancelar.');
      }
      if (![STATUS.PENDING, STATUS.IN_PROGRESS].includes(match.status_id)) {
        throw new HttpError(409, 'Esta partida já terminou.', 'NOT_ACTIVE');
      }
      await Match.setMatchStatus(matchId, STATUS.CANCELLED, conn);

      const others = [...accepted, ...invited].filter((p) => Number(p.user_id) !== userId);
      await Notification.createMany(
        others.map((p) => ({
          userId: p.user_id,
          typeId: Notification.TYPE.MATCH,
          title: 'Partida cancelada',
          subtitle: `${me.name} cancelou ${match.game_name} · ${match.format_name}.`,
          actionType: 'MATCH_CANCELLED',
          referenceId: matchId,
        })),
        conn
      );
    });

    return res.status(200).json({ success: true });
  } catch (error) {
    return sendError(res, error, 'Erro ao cancelar partida');
  }
};

const MAX_CHAT_MESSAGE_LENGTH = 1000;

exports.getChatMessages = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);
    const access = await Match.findChatAccess(matchId, userId);
    if (!access) throw new HttpError(404, 'Partida não encontrada.');
    if (!access.canRead) {
      throw new HttpError(403, 'Só quem aceitou a partida pode ver o chat da mesa.');
    }

    const afterId = toPositiveInt(req.query.after_id) ?? 0;
    const messages = await Match.findChatMessages(matchId, afterId);
    return res.status(200).json({
      success: true,
      can_send: access.canSend,
      messages: messages.map((m) => ({ ...m, is_me: m.sender_id === userId })),
    });
  } catch (error) {
    return sendError(res, error, 'Erro ao ler o chat da mesa');
  }
};

exports.sendChatMessage = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);
    const content = typeof req.body?.content === 'string' ? req.body.content.trim() : '';
    if (!content) throw new HttpError(400, 'A mensagem não pode estar vazia.');
    if (content.length > MAX_CHAT_MESSAGE_LENGTH) {
      throw new HttpError(400, `Máximo de ${MAX_CHAT_MESSAGE_LENGTH} carateres.`);
    }

    const access = await Match.findChatAccess(matchId, userId);
    if (!access) throw new HttpError(404, 'Partida não encontrada.');
    if (!access.canSend) {
      throw new HttpError(403, 'O chat desta mesa está fechado.', 'CHAT_CLOSED');
    }

    const id = await Match.createChatMessage({ matchId, senderId: userId, content });
    return res.status(201).json({ success: true, id });
  } catch (error) {
    return sendError(res, error, 'Erro ao enviar mensagem no chat da mesa');
  }
};

exports._internal = { computeInviteExpiry, parseCreateBody, HttpError };
