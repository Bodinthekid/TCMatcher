const Match = require('../models/Match');

const { STATUS, PARTICIPANT, ORIGIN } = Match;

// Limites anti-spam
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

/**
 * Prazo para os convidados responderem, de acordo com o horário escolhido:
 *  now = 30 min · in30Min = 1h30 · tonight = fim do dia · thisWeekend = fim de domingo.
 * Nunca menos de 1 hora para "tonight"/"thisWeekend".
 */
function computeInviteExpiry(startTime, now = new Date()) {
  const plusMinutes = (min) => new Date(now.getTime() + min * 60 * 1000);
  const atLeastOneHour = (date) => (date.getTime() - now.getTime() < 3600 * 1000 ? plusMinutes(60) : date);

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
      const daysToSunday = (7 - end.getDay()) % 7; // 0 = domingo
      end.setDate(end.getDate() + daysToSunday);
      end.setHours(23, 59, 0, 0);
      return atLeastOneHour(end);
    }
    case 'now':
    default:
      return plusMinutes(30);
  }
}

/** Valida o corpo de POST /api/matches (sem tocar na base de dados). */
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

// Corre `work(conn)` numa transação e devolve o resultado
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

// Formata uma partida para o app
function toApiMatch(m, currentUserId) {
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
    created_by: m.created_by,
    is_creator: m.created_by === currentUserId,
    my_status: m.my_status_id === PARTICIPANT.INVITED ? 'INVITED' : 'ACCEPTED',
    created_at: m.created_at,
    invite_expires_at: m.invite_expires_at,
    started_at: m.started_at,
    participants: m.participants.map((p) => ({
      user_id: p.user_id,
      name: p.name,
      username: p.username,
      avatar_url: p.avatar_url,
      status: p.status_code,
      is_creator: p.user_id === m.created_by,
      is_me: p.user_id === currentUserId,
    })),
  };
}

/**
 * POST /api/matches
 * Body: { format_id, invited_user_ids: [..], origin: 'CHALLENGE'|'SEARCH',
 *         play_style: 'casual'|'competitive', start_time: 'now'|'in30Min'|'tonight'|'thisWeekend' }
 * Cria a partida (quem cria já aceitou) e envia os convites.
 */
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

      return Match.createWithParticipants(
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
    });

    return res.status(201).json({ success: true, match_id: matchId });
  } catch (error) {
    return sendError(res, error, 'Erro ao criar partida');
  }
};

/**
 * GET /api/matches/active
 * Convites recebidos/enviados e partidas em andamento do utilizador.
 */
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

// Carrega e bloqueia a partida, garantindo que o utilizador participa nela
async function loadForAction(conn, matchId, userId) {
  await Match.expireStale(conn);
  const match = await Match.lockMatch(matchId, conn);
  if (!match) throw new HttpError(404, 'Partida não encontrada.');

  const participants = await Match.findParticipants(matchId, conn);
  const me = participants.find((p) => p.user_id === userId);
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

/** POST /api/matches/:id/accept — aceitar um convite. */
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
    });

    return res.status(200).json({ success: true });
  } catch (error) {
    return sendError(res, error, 'Erro ao aceitar partida');
  }
};

/**
 * POST /api/matches/:id/decline — recusar o convite ou sair antes de começar.
 * Se deixarem de haver jogadores suficientes, a partida é cancelada.
 */
exports.declineMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);

    const cancelled = await inTransaction(async (conn) => {
      const { match, me, accepted, invited } = await loadForAction(conn, matchId, userId);
      if (match.status_id !== STATUS.PENDING) {
        throw new HttpError(409, 'Só podes sair antes de a partida começar.', 'NOT_PENDING');
      }
      if (match.created_by === userId) {
        throw new HttpError(400, 'Criaste esta partida: usa "Cancel".');
      }
      if (![PARTICIPANT.INVITED, PARTICIPANT.ACCEPTED].includes(me.status_id)) return false;

      const nextStatus =
        me.status_id === PARTICIPANT.INVITED ? PARTICIPANT.DECLINED : PARTICIPANT.LEFT;
      await Match.setParticipantStatus(matchId, userId, nextStatus, conn);

      // Jogadores que ainda podem jogar (aceites + à espera de resposta), sem mim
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

/**
 * POST /api/matches/:id/start — quem criou começa a partida
 * (precisa do mínimo de jogadores aceites; quem não respondeu fica de fora).
 */
exports.startMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);

    await inTransaction(async (conn) => {
      const { match, accepted } = await loadForAction(conn, matchId, userId);
      if (match.created_by !== userId) {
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
    });

    return res.status(200).json({ success: true });
  } catch (error) {
    return sendError(res, error, 'Erro ao começar partida');
  }
};

/**
 * POST /api/matches/:id/cancel — quem criou cancela (à espera ou em andamento).
 * (Na etapa dos resultados, uma partida em andamento passa a terminar com "Finish".)
 */
exports.cancelMatch = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const matchId = matchIdFrom(req);

    await inTransaction(async (conn) => {
      const { match } = await loadForAction(conn, matchId, userId);
      if (match.created_by !== userId) {
        throw new HttpError(403, 'Só quem criou a partida a pode cancelar.');
      }
      if (![STATUS.PENDING, STATUS.IN_PROGRESS].includes(match.status_id)) {
        throw new HttpError(409, 'Esta partida já terminou.', 'NOT_ACTIVE');
      }
      await Match.setMatchStatus(matchId, STATUS.CANCELLED, conn);
    });

    return res.status(200).json({ success: true });
  } catch (error) {
    return sendError(res, error, 'Erro ao cancelar partida');
  }
};

const MAX_CHAT_MESSAGE_LENGTH = 1000;

/**
 * GET /api/matches/:id/messages?after_id=123
 * Mensagens do chat da mesa (só para quem aceitou). `after_id` devolve só as novas.
 */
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

/**
 * POST /api/matches/:id/messages  Body: { content }
 * Envia uma mensagem para o chat da mesa (enquanto a partida está ativa).
 */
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

// Exportado só para testes
exports._internal = { computeInviteExpiry, parseCreateBody, HttpError };
