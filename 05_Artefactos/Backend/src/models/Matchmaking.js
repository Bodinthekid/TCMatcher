/**
 * Consultas do matchmaking: formatos, perfil de jogo do jogador, jogadores
 * disponíveis (visíveis, online e fora de partidas) e pesquisa.
 */
const db = require('../config/data_base');

// IDs fixos das tabelas de referência (ver Base_Dados/seed.sql)
const PLAYER_ACCOUNT_TYPE_ID = 1;
const PRESENCE_ONLINE = 1;
const PRESENCE_AVAILABLE = 2;
const MATCH_STATUS_IN_PROGRESS = 2;
const PARTICIPANT_ACCEPTED = 2;

// Colunas públicas de um jogador (nunca inclui email nem localização)
const PUBLIC_PLAYER_COLUMNS = `
  u.id,
  u.name,
  u.username,
  u.avatar_url,
  COALESCE(pp.presence_status_id, ${PRESENCE_AVAILABLE}) AS presence_status_id,
  COALESCE(ps.code, 'AVAILABLE_TO_PLAY') AS presence_status_code,
  COALESCE(ps.name, 'Available to Play') AS presence_status_name,
  COALESCE(el.code, 'CASUAL') AS experience_code,
  COALESCE(el.name, 'Casual') AS experience_name,
  EXISTS (
    SELECT 1 FROM user_connections uc
    WHERE uc.status_id = 2
      AND ((uc.requester_id = ? AND uc.addressee_id = u.id)
        OR (uc.addressee_id = ? AND uc.requester_id = u.id))
  ) AS is_connection,
  EXISTS (
    SELECT 1 FROM match_participants mp
    INNER JOIN matches m ON m.id = mp.match_id
    WHERE mp.user_id = u.id
      AND mp.status_id = ${PARTICIPANT_ACCEPTED}
      AND m.status_id = ${MATCH_STATUS_IN_PROGRESS}
  ) AS in_match,
  (SELECT COUNT(*) FROM match_participants ab
   WHERE ab.user_id = u.id AND ab.status_id = 5) AS abandoned_count`;

const PUBLIC_PLAYER_JOINS = `
  FROM users u
  JOIN players pp ON pp.user_id = u.id
  LEFT JOIN presence_statuses ps ON ps.id = pp.presence_status_id
  LEFT JOIN experience_levels el ON el.id = pp.experience_level_id`;

// Escapa os carateres especiais do LIKE (% e _) vindos do utilizador
function escapeLike(value) {
  return value.replace(/[\\%_]/g, (c) => `\\${c}`);
}

const Matchmaking = {
  async findFormats() {
    const [rows] = await db.query(
      `SELECT f.id, f.game_id, g.name AS game_name, f.code, f.name,
              f.min_players, f.max_players
       FROM game_formats f
       INNER JOIN tcg_games g ON g.id = f.game_id
       ORDER BY g.id ASC, f.id ASC`
    );
    return rows;
  },

  async findFormatById(formatId) {
    const [rows] = await db.query(
      'SELECT id, game_id, code, name, min_players, max_players FROM game_formats WHERE id = ?',
      [formatId]
    );
    return rows[0] || null;
  },

  // Perfil mínimo do utilizador atual: estilo de jogo e jogos favoritos
  async findMyMatchProfile(userId) {
    const [rows] = await db.query(
      `SELECT COALESCE(el.code, 'CASUAL') AS experience_code
       FROM users u
       LEFT JOIN players pp ON pp.user_id = u.id
       LEFT JOIN experience_levels el ON el.id = pp.experience_level_id
       WHERE u.id = ?`,
      [userId]
    );
    const [games] = await db.query(
      'SELECT game_id FROM player_games WHERE user_id = ?',
      [userId]
    );
    return {
      experience_code: rows[0]?.experience_code ?? 'CASUAL',
      game_ids: games.map((g) => g.game_id),
    };
  },

  /**
   * Dos utilizadores em `userIds`, devolve os que podem jogar agora:
   * jogadores visíveis, Online ou Available to Play, fora de uma partida
   * em andamento e (opcionalmente) que jogam `gameId`.
   */
  async findAvailablePlayers({ userIds, currentUserId, gameId }) {
    if (!userIds.length) return [];

    const params = [currentUserId, currentUserId, userIds, PLAYER_ACCOUNT_TYPE_ID];
    let gameFilter = '';
    if (gameId) {
      gameFilter = `AND EXISTS (
        SELECT 1 FROM player_games pg WHERE pg.user_id = u.id AND pg.game_id = ?
      )`;
      params.push(gameId);
    }

    const [rows] = await db.query(
      `SELECT ${PUBLIC_PLAYER_COLUMNS}
       ${PUBLIC_PLAYER_JOINS}
       WHERE u.id IN (?)
         AND u.account_type_id = ?
         AND pp.is_visible = 1
         AND COALESCE(pp.presence_status_id, ${PRESENCE_AVAILABLE})
             IN (${PRESENCE_ONLINE}, ${PRESENCE_AVAILABLE})
         ${gameFilter}
       HAVING in_match = 0`,
      params
    );
    return rows;
  },

  // Busca de jogadores por nome ou @username (para criar partidas presenciais)
  async searchPlayers({ query, currentUserId, limit = 20 }) {
    const escaped = escapeLike(query);
    const contains = `%${escaped}%`;
    const prefix = `${escaped}%`;

    const [rows] = await db.query(
      `SELECT ${PUBLIC_PLAYER_COLUMNS}
       ${PUBLIC_PLAYER_JOINS}
       WHERE u.id <> ?
         AND u.account_type_id = ?
         AND pp.is_visible = 1
         AND (u.name LIKE ? OR u.username LIKE ?)
       ORDER BY
         (u.username = ?) DESC,
         (u.username LIKE ?) DESC,
         (u.name LIKE ?) DESC,
         u.name ASC
       LIMIT ?`,
      [
        currentUserId,
        currentUserId,
        currentUserId,
        PLAYER_ACCOUNT_TYPE_ID,
        contains,
        contains,
        query,
        prefix,
        prefix,
        limit,
      ]
    );
    return rows;
  },

  // Jogos favoritos de vários utilizadores, agrupados por user_id
  async findGamesByUserIds(userIds) {
    const result = new Map();
    if (!userIds.length) return result;

    const [rows] = await db.query(
      `SELECT pg.user_id, g.id, g.name
       FROM player_games pg
       INNER JOIN tcg_games g ON g.id = pg.game_id
       WHERE pg.user_id IN (?)
       ORDER BY g.id ASC`,
      [userIds]
    );
    for (const row of rows) {
      if (!result.has(row.user_id)) result.set(row.user_id, []);
      result.get(row.user_id).push({ id: row.id, name: row.name });
    }
    return result;
  },
};

module.exports = Matchmaking;
