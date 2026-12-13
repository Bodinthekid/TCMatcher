/**
 * Acesso à BD das partidas: criação com participantes, bloqueio para transações,
 * estados, votos do resultado, avaliações, QR code e chat da mesa.
 */
const db = require('../config/data_base');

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
  ABANDONED: 5, // desistência durante a partida ou a votação (conta como derrota)
};

const ORIGIN = {
  CHALLENGE: 1,
  QR_CODE: 2,
  SEARCH: 3,
  REMATCH: 4,
};

const RESULT = {
  WIN: 1,
  LOSS: 2,
  DRAW: 3,
};

const PLAYER_ACCOUNT_TYPE_ID = 1;

const Match = {
  STATUS,
  PARTICIPANT,
  ORIGIN,
  RESULT,

  getConnection() {
    return db.getConnection();
  },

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
      `SELECT f.id, f.game_id, g.name AS game_name, f.name, f.min_players, f.max_players
       FROM game_formats f
       INNER JOIN tcg_games g ON g.id = f.game_id
       WHERE f.id = ?`,
      [formatId]
    );
    return rows[0] || null;
  },

  async findUserName(userId, conn = db) {
    const [rows] = await conn.query('SELECT name FROM users WHERE id = ? LIMIT 1', [userId]);
    return rows[0]?.name || 'A player';
  },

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

  async countCreatedInLastHour(userId, conn = db) {
    const [rows] = await conn.query(
      `SELECT COUNT(*) AS total FROM matches
       WHERE created_by = ? AND created_at > (NOW() - INTERVAL 1 HOUR)`,
      [userId]
    );
    return Number(rows[0].total);
  },

  async countPendingCreatedBy(userId, conn = db) {
    const [rows] = await conn.query(
      'SELECT COUNT(*) AS total FROM matches WHERE created_by = ? AND status_id = ?',
      [userId, STATUS.PENDING]
    );
    return Number(rows[0].total);
  },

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
    {
      gameId,
      formatId,
      originId,
      createdBy,
      isCompetitive,
      inviteExpiresAt,
      invitedIds,
      rematchOfId = null,
    },
    conn
  ) {
    const [result] = await conn.query(
      `INSERT INTO matches
         (game_id, format_id, status_id, origin_id, created_by, is_competitive,
          invite_expires_at, rematch_of_id)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        gameId,
        formatId,
        STATUS.PENDING,
        originId,
        createdBy,
        isCompetitive ? 1 : 0,
        inviteExpiresAt,
        rematchOfId,
      ]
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

  async lockMatch(matchId, conn) {
    const [rows] = await conn.query(
      `SELECT m.id, m.status_id, m.created_by, m.format_id, m.game_id,
              m.is_competitive, m.report_deadline_at, m.resolved_at, m.origin_id,
              (m.resolved_at IS NOT NULL AND m.resolved_at > (NOW() - INTERVAL 24 HOUR)) AS resolved_recently,
              (m.report_deadline_at IS NOT NULL AND m.report_deadline_at < NOW()) AS deadline_passed,
              g.name AS game_name, f.name AS format_name,
              f.min_players, f.max_players
       FROM matches m
       INNER JOIN tcg_games g ON g.id = m.game_id
       INNER JOIN game_formats f ON f.id = m.format_id
       WHERE m.id = ?
       FOR UPDATE`,
      [matchId]
    );
    return rows[0] || null;
  },

  async findParticipants(matchId, conn = db) {
    const [rows] = await conn.query(
      `SELECT mp.user_id, mp.status_id, mp.reported_winner_id, mp.reported_draw,
              mp.reported_at, mp.result_id, u.name
       FROM match_participants mp
       INNER JOIN users u ON u.id = mp.user_id
       WHERE mp.match_id = ?`,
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
    let extra = '';
    if (statusId === STATUS.IN_PROGRESS) {
      extra = ', started_at = NOW(), invite_expires_at = NULL';
    } else if (statusId === STATUS.AWAITING_RESULTS) {
      extra = ', finished_at = NOW(), report_deadline_at = DATE_ADD(NOW(), INTERVAL 24 HOUR)';
    } else if ([STATUS.CANCELLED, STATUS.EXPIRED, STATUS.UNCONFIRMED].includes(statusId)) {
      extra = ', resolved_at = NOW()';
    }
    await conn.query(`UPDATE matches SET status_id = ?${extra} WHERE id = ?`, [
      statusId,
      matchId,
    ]);
  },

  async setParticipantReport(matchId, userId, { winnerId, isDraw }, conn) {
    await conn.query(
      `UPDATE match_participants
       SET reported_winner_id = ?, reported_draw = ?, reported_at = NOW()
       WHERE match_id = ? AND user_id = ?`,
      [isDraw ? null : winnerId, isDraw ? 1 : 0, matchId, userId]
    );
  },

  /** Só muda o estado (sem mexer em datas). Ex.: DISPUTED -> AWAITING_RESULTS. */
  /** Desistência: o jogador sai, fica com derrota e o voto dele é apagado. */
  async markAbandoned(matchId, userId, conn) {
    await conn.query(
      `UPDATE match_participants
       SET status_id = ?, result_id = ?, abandoned_at = NOW(),
           reported_winner_id = NULL, reported_draw = 0, reported_at = NULL
       WHERE match_id = ? AND user_id = ?`,
      [PARTICIPANT.ABANDONED, RESULT.LOSS, matchId, userId]
    );
  },

  /** Anula os votos que davam a vitória a um jogador (ex.: porque ele abandonou). */
  async clearVotesFor(matchId, winnerId, conn) {
    await conn.query(
      `UPDATE match_participants
       SET reported_winner_id = NULL, reported_draw = 0, reported_at = NULL
       WHERE match_id = ? AND reported_winner_id = ?`,
      [matchId, winnerId]
    );
  },

  async setStatusOnly(matchId, statusId, conn) {
    await conn.query('UPDATE matches SET status_id = ? WHERE id = ?', [statusId, matchId]);
  },

  /** Partidas à espera do resultado (ou em disputa) cujo prazo de 24 h já passou. */
  async findPastReportDeadline(conn = db, limit = 50) {
    const [rows] = await conn.query(
      `SELECT id FROM matches
       WHERE status_id IN (?, ?)
         AND report_deadline_at IS NOT NULL
         AND report_deadline_at < NOW()
       ORDER BY report_deadline_at ASC
       LIMIT ?`,
      [STATUS.AWAITING_RESULTS, STATUS.DISPUTED, limit]
    );
    return rows.map((r) => r.id);
  },

  async confirmMatchResult(matchId, { winnerId, isDraw, participantIds }, conn) {
    await conn.query(
      `UPDATE matches
       SET status_id = ?, winner_id = ?, is_draw = ?, resolved_at = NOW()
       WHERE id = ?`,
      [STATUS.CONFIRMED, isDraw ? null : winnerId, isDraw ? 1 : 0, matchId]
    );

    for (const uid of participantIds) {
      const resultId = isDraw
        ? RESULT.DRAW
        : Number(uid) === Number(winnerId)
          ? RESULT.WIN
          : RESULT.LOSS;
      await conn.query(
        `UPDATE match_participants
         SET result_id = ?
         WHERE match_id = ? AND user_id = ?`,
        [resultId, matchId, uid]
      );
    }
  },

  async upsertRating({ matchId, raterId, ratedId, stars, comment }, conn = db) {
    const cleanComment =
      typeof comment === 'string' && comment.trim().length > 0
        ? comment.trim().slice(0, 300)
        : null;
    try {
      await conn.query(
        `INSERT INTO match_ratings (match_id, rater_id, rated_id, stars, comment)
         VALUES (?, ?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE
           stars = VALUES(stars),
           comment = VALUES(comment),
           created_at = NOW()`,
        [matchId, raterId, ratedId, stars, cleanComment]
      );
    } catch (err) {
      if (err.code === 'ER_BAD_FIELD_ERROR') {
        await conn.query(
          `INSERT INTO match_ratings (match_id, rater_id, rated_id, stars)
           VALUES (?, ?, ?, ?)
           ON DUPLICATE KEY UPDATE
             stars = VALUES(stars),
             created_at = NOW()`,
          [matchId, raterId, ratedId, stars]
        );
      } else {
        throw err;
      }
    }
  },

  async dropUnansweredInvites(matchId, conn) {
    await conn.query(
      'UPDATE match_participants SET status_id = ? WHERE match_id = ? AND status_id = ?',
      [PARTICIPANT.DECLINED, matchId, PARTICIPANT.INVITED]
    );
  },

  // ---------------------------------------------------------------------------
  // Chat da mesa
  // ---------------------------------------------------------------------------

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
    const active = [
      STATUS.PENDING,
      STATUS.IN_PROGRESS,
      STATUS.AWAITING_RESULTS,
      STATUS.DISPUTED,
    ].includes(row.status_id);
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

  // ---------------------------------------------------------------------------
  // QR code: quem mostra o QR cria/abre a partida; quem lê entra (já aceite)
  // ---------------------------------------------------------------------------

  async setJoinToken(matchId, tokenHash, expiresAt, conn) {
    await conn.query(
      'UPDATE matches SET join_token_hash = ?, join_token_expires_at = ? WHERE id = ?',
      [tokenHash, expiresAt, matchId]
    );
  },

  async clearJoinToken(matchId, conn) {
    await conn.query(
      'UPDATE matches SET join_token_hash = NULL, join_token_expires_at = NULL WHERE id = ?',
      [matchId]
    );
  },

  /** Partida do QR (bloqueada até ao fim da transação), se o código ainda for válido. */
  async lockByJoinToken(tokenHash, conn) {
    const [rows] = await conn.query(
      `SELECT m.id, m.status_id, m.created_by, m.format_id, m.game_id,
              g.name AS game_name, f.name AS format_name, f.min_players, f.max_players,
              (m.join_token_expires_at IS NOT NULL AND m.join_token_expires_at > NOW()) AS token_valid
       FROM matches m
       INNER JOIN tcg_games g ON g.id = m.game_id
       INNER JOIN game_formats f ON f.id = m.format_id
       WHERE m.join_token_hash = ?
       FOR UPDATE`,
      [tokenHash]
    );
    return rows[0] || null;
  },

  /** Entra na partida já como aceite (novo participante ou convidado que estava pendente). */
  async upsertAcceptedParticipant(matchId, userId, conn) {
    await conn.query(
      `INSERT INTO match_participants (match_id, user_id, status_id, joined_at)
       VALUES (?, ?, ?, NOW())
       ON DUPLICATE KEY UPDATE status_id = VALUES(status_id), joined_at = NOW()`,
      [matchId, userId, PARTICIPANT.ACCEPTED]
    );
  },

  // ---------------------------------------------------------------------------
  // Loja sugerida: loja do mapa (OSM) mais perto do ponto médio dos jogadores
  // ---------------------------------------------------------------------------

  /** Partidas ativas (à espera ou a jogar) com 2+ aceites e ainda sem loja sugerida. */
  async findNeedingStoreSuggestion(matchIds) {
    if (!matchIds.length) return [];
    const [rows] = await db.query(
      `SELECT m.id
       FROM matches m
       WHERE m.id IN (?)
         AND m.suggested_store_id IS NULL
         AND m.status_id IN (?, ?)
         AND (SELECT COUNT(*) FROM match_participants p
              WHERE p.match_id = m.id AND p.status_id = ?) >= 2`,
      [matchIds, STATUS.PENDING, STATUS.IN_PROGRESS, PARTICIPANT.ACCEPTED]
    );
    return rows.map((r) => r.id);
  },

  /** Localizações aproximadas (últimas 24 h) dos jogadores aceites da partida. */
  async findParticipantLocations(matchId) {
    const [rows] = await db.query(
      `SELECT pl.lat, pl.lon
       FROM match_participants mp
       INNER JOIN player_locations pl ON pl.user_id = mp.user_id
       WHERE mp.match_id = ?
         AND mp.status_id = ?
         AND pl.updated_at > (NOW() - INTERVAL 24 HOUR)`,
      [matchId, PARTICIPANT.ACCEPTED]
    );
    return rows.map((r) => ({ lat: Number(r.lat), lon: Number(r.lon) }));
  },

  /** Lojas do mapa dentro de uma caixa à volta de um ponto (para escolher a mais perto). */
  async findStoresAround(lat, lon, radiusM, limit = 300) {
    const dLat = radiusM / 111320;
    const cosLat = Math.cos((lat * Math.PI) / 180);
    const dLon = radiusM / (111320 * (Math.abs(cosLat) < 1e-6 ? 1e-6 : cosLat));
    const [rows] = await db.query(
      `SELECT id, name, address, city, lat, lon
       FROM stores_map
       WHERE lat BETWEEN ? AND ? AND lon BETWEEN ? AND ?
       LIMIT ?`,
      [lat - dLat, lat + dLat, lon - dLon, lon + dLon, limit]
    );
    return rows.map((r) => ({ ...r, lat: Number(r.lat), lon: Number(r.lon) }));
  },

  async setSuggestedStore(matchId, storeId) {
    await db.query(
      'UPDATE matches SET suggested_store_id = ? WHERE id = ? AND suggested_store_id IS NULL',
      [storeId, matchId]
    );
  },

  async _hydrateMatches(matches, userId) {
    if (!matches.length) return [];
    const matchIds = matches.map((m) => m.id);

    const [participants] = await db.query(
      `SELECT mp.match_id, mp.user_id, mp.status_id, mps.code AS status_code,
              mp.reported_winner_id, mp.reported_draw, mp.reported_at, mp.result_id,
              u.name, u.username, u.avatar_url
       FROM match_participants mp
       INNER JOIN match_participant_statuses mps ON mps.id = mp.status_id
       INNER JOIN users u ON u.id = mp.user_id
       WHERE mp.match_id IN (?)
       ORDER BY mp.match_id, (mp.status_id = ?) DESC, u.name`,
      [matchIds, PARTICIPANT.ACCEPTED]
    );

    const [myRatings] = await db.query(
      `SELECT match_id, rated_id
       FROM match_ratings
       WHERE match_id IN (?) AND rater_id = ?`,
      [matchIds, userId]
    );

    return matches.map((m) => ({
      ...m,
      participants: participants.filter((p) => p.match_id === m.id),
      rated_user_ids: myRatings
        .filter((r) => r.match_id === m.id)
        .map((r) => Number(r.rated_id)),
    }));
  },

  async findByIdForUser(matchId, userId) {
    const [matches] = await db.query(
      `SELECT m.id, m.status_id, ms.code AS status_code, mo.code AS origin_code,
              m.game_id, g.name AS game_name,
              m.format_id, f.name AS format_name, f.min_players, f.max_players,
              m.is_competitive, m.created_by, m.created_at, m.invite_expires_at,
              m.started_at, m.finished_at, m.report_deadline_at,
              m.winner_id, m.is_draw, me.status_id AS my_status_id,
              m.suggested_store_id, sm.name AS store_name, sm.address AS store_address,
              sm.city AS store_city, sm.lat AS store_lat, sm.lon AS store_lon
       FROM matches m
       INNER JOIN match_participants me ON me.match_id = m.id AND me.user_id = ?
       INNER JOIN match_statuses ms ON ms.id = m.status_id
       INNER JOIN match_origins mo ON mo.id = m.origin_id
       INNER JOIN tcg_games g ON g.id = m.game_id
       INNER JOIN game_formats f ON f.id = m.format_id
       LEFT JOIN stores_map sm ON sm.id = m.suggested_store_id
       WHERE m.id = ?
       LIMIT 1`,
      [userId, matchId]
    );
    const hydrated = await Match._hydrateMatches(matches, userId);
    return hydrated[0] || null;
  },

  async findActiveForUser(userId) {
    const [matches] = await db.query(
      `SELECT m.id, m.status_id, ms.code AS status_code, mo.code AS origin_code,
              m.game_id, g.name AS game_name,
              m.format_id, f.name AS format_name, f.min_players, f.max_players,
              m.is_competitive, m.created_by, m.created_at, m.invite_expires_at,
              m.started_at, m.finished_at, m.report_deadline_at,
              m.winner_id, m.is_draw, me.status_id AS my_status_id,
              m.suggested_store_id, sm.name AS store_name, sm.address AS store_address,
              sm.city AS store_city, sm.lat AS store_lat, sm.lon AS store_lon
       FROM matches m
       INNER JOIN match_participants me ON me.match_id = m.id AND me.user_id = ?
       INNER JOIN match_statuses ms ON ms.id = m.status_id
       INNER JOIN match_origins mo ON mo.id = m.origin_id
       INNER JOIN tcg_games g ON g.id = m.game_id
       INNER JOIN game_formats f ON f.id = m.format_id
       LEFT JOIN stores_map sm ON sm.id = m.suggested_store_id
       WHERE m.status_id IN (?, ?, ?, ?)
         AND me.status_id IN (?, ?)
       ORDER BY m.created_at DESC`,
      [
        userId,
        STATUS.PENDING,
        STATUS.IN_PROGRESS,
        STATUS.AWAITING_RESULTS,
        STATUS.DISPUTED,
        PARTICIPANT.INVITED,
        PARTICIPANT.ACCEPTED,
      ]
    );
    return Match._hydrateMatches(matches, userId);
  },
};

module.exports = Match;
