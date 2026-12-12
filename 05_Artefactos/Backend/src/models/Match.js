const db = require('../config/data_base');

// IDs fixos das tabelas de referência (ver Base_Dados/seed.sql)
const STATUS = {
  PENDING: 1,
  IN_PROGRESS: 2,
  AWAITING_RESULTS: 3,
  CONFIRMED: 4,
  DISPUTED: 5,
  UNCONFIRMED: 6,
  CANCELLED: 7,
  EXPIRED: 8,
};

const PARTICIPANT = {
  INVITED: 1,
  ACCEPTED: 2,
  DECLINED: 3,
  LEFT: 4,
};

const ORIGIN = {
  CHALLENGE: 1,
  QR_CODE: 2,
  SEARCH: 3,
  REMATCH: 4,
};

const PLAYER_ACCOUNT_TYPE_ID = 1;

const Match = {
  STATUS,
  PARTICIPANT,
  ORIGIN,

  getConnection() {
    return db.getConnection();
  },

  /**
   * Expira convites antigos:
   *  - prazo do convite passou e ainda não há jogadores suficientes; ou
   *  - prazo passou há mais de 24 h (mesmo com jogadores suficientes, ninguém começou).
   */
  async expireStale(conn = db) {
    await conn.query(
      `UPDATE matches m
       INNER JOIN game_formats f ON f.id = m.format_id
       SET m.status_id = ?, m.resolved_at = NOW()
       WHERE m.status_id = ?
         AND m.invite_expires_at IS NOT NULL
         AND (
           (m.invite_expires_at < NOW()
             AND (SELECT COUNT(*) FROM match_participants p
                  WHERE p.match_id = m.id AND p.status_id = ?) < f.min_players)
           OR m.invite_expires_at < (NOW() - INTERVAL 24 HOUR)
         )`,
      [STATUS.EXPIRED, STATUS.PENDING, PARTICIPANT.ACCEPTED]
    );
  },

  async findFormatById(formatId, conn = db) {
    const [rows] = await conn.query(
      'SELECT id, game_id, name, min_players, max_players FROM game_formats WHERE id = ?',
      [formatId]
    );
    return rows[0] || null;
  },

  // Quantos destes ids são jogadores existentes
  async countPlayers(userIds, conn = db) {
    if (!userIds.length) return 0;
    const [rows] = await conn.query(
      'SELECT COUNT(*) AS total FROM users WHERE id IN (?) AND account_type_id = ?',
      [userIds, PLAYER_ACCOUNT_TYPE_ID]
    );
    return Number(rows[0].total);
  },

  async isPlayer(userId, conn = db) {
    return (await Match.countPlayers([userId], conn)) === 1;
  },

  // Partidas criadas por mim na última hora (anti-spam)
  async countCreatedInLastHour(userId, conn = db) {
    const [rows] = await conn.query(
      `SELECT COUNT(*) AS total FROM matches
       WHERE created_by = ? AND created_at > (NOW() - INTERVAL 1 HOUR)`,
      [userId]
    );
    return Number(rows[0].total);
  },

  // Convites que criei e ainda estão à espera
  async countPendingCreatedBy(userId, conn = db) {
    const [rows] = await conn.query(
      'SELECT COUNT(*) AS total FROM matches WHERE created_by = ? AND status_id = ?',
      [userId, STATUS.PENDING]
    );
    return Number(rows[0].total);
  },

  // Destes utilizadores, quais estão numa partida em andamento
  async findUsersInProgress(userIds, conn = db) {
    if (!userIds.length) return [];
    const [rows] = await conn.query(
      `SELECT DISTINCT mp.user_id
       FROM match_participants mp
       INNER JOIN matches m ON m.id = mp.match_id
       WHERE mp.user_id IN (?) AND mp.status_id = ? AND m.status_id = ?`,
      [userIds, PARTICIPANT.ACCEPTED, STATUS.IN_PROGRESS]
    );
    return rows.map((r) => r.user_id);
  },

  // Destes convidados, quais já têm um convite pendente comigo
  async findPendingWithUsers(creatorId, userIds, conn = db) {
    if (!userIds.length) return [];
    const [rows] = await conn.query(
      `SELECT DISTINCT other.user_id
       FROM matches m
       INNER JOIN match_participants me
         ON me.match_id = m.id AND me.user_id = ? AND me.status_id IN (?, ?)
       INNER JOIN match_participants other
         ON other.match_id = m.id AND other.user_id IN (?) AND other.status_id IN (?, ?)
       WHERE m.status_id = ?`,
      [
        creatorId,
        PARTICIPANT.INVITED,
        PARTICIPANT.ACCEPTED,
        userIds,
        PARTICIPANT.INVITED,
        PARTICIPANT.ACCEPTED,
        STATUS.PENDING,
      ]
    );
    return rows.map((r) => r.user_id);
  },

  async createWithParticipants(
    { gameId, formatId, originId, createdBy, isCompetitive, inviteExpiresAt, invitedIds },
    conn
  ) {
    const [result] = await conn.query(
      `INSERT INTO matches
         (game_id, format_id, status_id, origin_id, created_by, is_competitive, invite_expires_at)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [gameId, formatId, STATUS.PENDING, originId, createdBy, isCompetitive ? 1 : 0, inviteExpiresAt]
    );
    const matchId = result.insertId;

    const rows = [
      [matchId, createdBy, PARTICIPANT.ACCEPTED, new Date()],
      ...invitedIds.map((id) => [matchId, id, PARTICIPANT.INVITED, null]),
    ];
    await conn.query(
      'INSERT INTO match_participants (match_id, user_id, status_id, joined_at) VALUES ?',
      [rows]
    );
    return matchId;
  },

  // Lê a partida e bloqueia a linha até ao fim da transação
  async lockMatch(matchId, conn) {
    const [rows] = await conn.query(
      `SELECT m.id, m.status_id, m.created_by, m.format_id,
              f.min_players, f.max_players
       FROM matches m
       INNER JOIN game_formats f ON f.id = m.format_id
       WHERE m.id = ?
       FOR UPDATE`,
      [matchId]
    );
    return rows[0] || null;
  },

  async findParticipants(matchId, conn = db) {
    const [rows] = await conn.query(
      'SELECT user_id, status_id FROM match_participants WHERE match_id = ?',
      [matchId]
    );
    return rows;
  },

  async setParticipantStatus(matchId, userId, statusId, conn) {
    await conn.query(
      `UPDATE match_participants
       SET status_id = ?, joined_at = IF(? = ?, NOW(), joined_at)
       WHERE match_id = ? AND user_id = ?`,
      [statusId, statusId, PARTICIPANT.ACCEPTED, matchId, userId]
    );
  },

  async setMatchStatus(matchId, statusId, conn) {
    const extra =
      statusId === STATUS.IN_PROGRESS
        ? ', started_at = NOW(), invite_expires_at = NULL'
        : [STATUS.CANCELLED, STATUS.EXPIRED].includes(statusId)
          ? ', resolved_at = NOW()'
          : '';
    await conn.query(`UPDATE matches SET status_id = ?${extra} WHERE id = ?`, [
      statusId,
      matchId,
    ]);
  },

  // Quem não respondeu ao convite fica de fora quando a partida começa
  async dropUnansweredInvites(matchId, conn) {
    await conn.query(
      'UPDATE match_participants SET status_id = ? WHERE match_id = ? AND status_id = ?',
      [PARTICIPANT.DECLINED, matchId, PARTICIPANT.INVITED]
    );
  },

  // ---------------------------------------------------------------------------
  // Chat da mesa
  // ---------------------------------------------------------------------------

  /**
   * Acesso ao chat da partida para este utilizador:
   *  - só quem aceitou (não convidados pendentes nem quem saiu);
   *  - pode escrever enquanto a partida está ativa;
   *  - pode ler até 24 h depois de a partida terminar.
   * Devolve { canRead, canSend } ou null se a partida não existir / não participo.
   */
  async findChatAccess(matchId, userId) {
    const [rows] = await db.query(
      `SELECT m.status_id, mp.status_id AS my_status_id,
              (COALESCE(m.resolved_at, m.finished_at, m.created_at)
                 > (NOW() - INTERVAL 24 HOUR)) AS recently_ended
       FROM matches m
       INNER JOIN match_participants mp ON mp.match_id = m.id AND mp.user_id = ?
       WHERE m.id = ?`,
      [userId, matchId]
    );
    const row = rows[0];
    if (!row) return null;

    const accepted = row.my_status_id === PARTICIPANT.ACCEPTED;
    const active = [STATUS.PENDING, STATUS.IN_PROGRESS, STATUS.AWAITING_RESULTS].includes(
      row.status_id
    );
    return {
      canRead: accepted && (active || Boolean(row.recently_ended)),
      canSend: accepted && active,
    };
  },

  async findChatMessages(matchId, afterId = 0, limit = 200) {
    const [rows] = await db.query(
      `SELECT mm.id, mm.sender_id, mm.content, mm.sent_at,
              u.name AS sender_name, u.username AS sender_username,
              u.avatar_url AS sender_avatar_url
       FROM match_messages mm
       INNER JOIN users u ON u.id = mm.sender_id
       WHERE mm.match_id = ? AND mm.id > ?
       ORDER BY mm.id ASC
       LIMIT ?`,
      [matchId, afterId, limit]
    );
    return rows;
  },

  async createChatMessage({ matchId, senderId, content }) {
    const [result] = await db.query(
      'INSERT INTO match_messages (match_id, sender_id, content) VALUES (?, ?, ?)',
      [matchId, senderId, content]
    );
    return result.insertId;
  },

  /**
   * Partidas ativas em que participo (convidado ou aceite):
   * à espera de jogadores ou em andamento.
   */
  async findActiveForUser(userId) {
    const [matches] = await db.query(
      `SELECT m.id, m.status_id, ms.code AS status_code, mo.code AS origin_code,
              m.game_id, g.name AS game_name,
              m.format_id, f.name AS format_name, f.min_players, f.max_players,
              m.is_competitive, m.created_by, m.created_at, m.invite_expires_at,
              m.started_at, me.status_id AS my_status_id
       FROM matches m
       INNER JOIN match_participants me ON me.match_id = m.id AND me.user_id = ?
       INNER JOIN match_statuses ms ON ms.id = m.status_id
       INNER JOIN match_origins mo ON mo.id = m.origin_id
       INNER JOIN tcg_games g ON g.id = m.game_id
       INNER JOIN game_formats f ON f.id = m.format_id
       WHERE m.status_id IN (?, ?)
         AND me.status_id IN (?, ?)
       ORDER BY m.created_at DESC`,
      [
        userId,
        STATUS.PENDING,
        STATUS.IN_PROGRESS,
        PARTICIPANT.INVITED,
        PARTICIPANT.ACCEPTED,
      ]
    );
    if (!matches.length) return [];

    const [participants] = await db.query(
      `SELECT mp.match_id, mp.user_id, mp.status_id, mps.code AS status_code,
              u.name, u.username, u.avatar_url
       FROM match_participants mp
       INNER JOIN match_participant_statuses mps ON mps.id = mp.status_id
       INNER JOIN users u ON u.id = mp.user_id
       WHERE mp.match_id IN (?)
       ORDER BY mp.match_id, (mp.status_id = ?) DESC, u.name`,
      [matches.map((m) => m.id), PARTICIPANT.ACCEPTED]
    );

    return matches.map((m) => ({
      ...m,
      participants: participants.filter((p) => p.match_id === m.id),
    }));
  },
};

module.exports = Match;
