const db = require('../config/data_base');

const MATCH_CONFIRMED = 4;
const PARTICIPANT_ACCEPTED = 2;
const PARTICIPANT_ABANDONED = 5;

/**
 * Linhas que contam para as estatísticas (para usar num WHERE com `mp` e `m`):
 *  - partidas CONFIRMED em que o jogador ficou até ao fim; ou
 *  - desistências (contam sempre como derrota, mesmo que a mesa não confirme).
 * Parâmetros: [ACCEPTED, CONFIRMED, ABANDONED]
 */
const COUNTED_ROWS_SQL = `
  m.counts_for_stats = 1
  AND mp.result_id IS NOT NULL
  AND ((mp.status_id = ? AND m.status_id = ?) OR mp.status_id = ?)`;
const COUNTED_ROWS_PARAMS = [PARTICIPANT_ACCEPTED, MATCH_CONFIRMED, PARTICIPANT_ABANDONED];
const PLAYED_AT_SQL = 'COALESCE(mp.abandoned_at, m.resolved_at, m.finished_at, m.created_at)';
const RESULT_WIN = 1;
const RESULT_LOSS = 2;
const RESULT_DRAW = 3;

/**
 * Win rate combinado pelo grupo: (vitórias + 0,5 × empates) / partidas, em %.
 * Ex.: 3V 1D 1E em 5 partidas => (3 + 0,5) / 5 = 70%.
 */
function winRate(wins, draws, matches) {
  if (!matches) return 0;
  return Math.round(((Number(wins) + 0.5 * Number(draws)) / Number(matches)) * 100);
}

function summarize(rows) {
  const matches = rows.reduce((a, r) => a + Number(r.matches), 0);
  const wins = rows.reduce((a, r) => a + Number(r.wins), 0);
  const losses = rows.reduce((a, r) => a + Number(r.losses), 0);
  const draws = rows.reduce((a, r) => a + Number(r.draws), 0);
  return { matches, wins, losses, draws, win_rate: winRate(wins, draws, matches) };
}

function formatPlacement(placement) {
  const n = Number(placement);
  if (!Number.isInteger(n) || n <= 0) return '-';
  const mod100 = n % 100;
  if (mod100 >= 11 && mod100 <= 13) return `${n}th`;
  switch (n % 10) {
    case 1:
      return `${n}st`;
    case 2:
      return `${n}nd`;
    case 3:
      return `${n}rd`;
    default:
      return `${n}th`;
  }
}

const PlayerStats = {
  formatPlacement,
  winRate,

  /**
   * Estatísticas de sempre (partidas CONFIRMED que contam), no geral,
   * por jogo e por formato. Cada bloco: matches, wins, losses, draws, win_rate.
   */
  async getAllTimeStats(userId, conn = db) {
    const [rows] = await conn.query(
      `SELECT m.game_id, g.name AS game_name, m.format_id, f.name AS format_name,
              COUNT(*) AS matches,
              SUM(mp.result_id = ?) AS wins,
              SUM(mp.result_id = ?) AS losses,
              SUM(mp.result_id = ?) AS draws
       FROM match_participants mp
       INNER JOIN matches m ON m.id = mp.match_id
       INNER JOIN tcg_games g ON g.id = m.game_id
       INNER JOIN game_formats f ON f.id = m.format_id
       WHERE mp.user_id = ?
         AND ${COUNTED_ROWS_SQL}
       GROUP BY m.game_id, g.name, m.format_id, f.name
       ORDER BY m.game_id, m.format_id`,
      [RESULT_WIN, RESULT_LOSS, RESULT_DRAW, userId, ...COUNTED_ROWS_PARAMS]
    );

    const byFormat = rows.map((r) => ({
      game_id: Number(r.game_id),
      game_name: r.game_name,
      format_id: Number(r.format_id),
      format_name: r.format_name,
      ...summarize([r]),
    }));

    const gameIds = [...new Set(byFormat.map((r) => r.game_id))];
    const byGame = gameIds.map((gameId) => {
      const gameRows = rows.filter((r) => Number(r.game_id) === gameId);
      return {
        game_id: gameId,
        game_name: gameRows[0].game_name,
        ...summarize(gameRows),
        formats: byFormat.filter((f) => f.game_id === gameId),
      };
    });

    return { overall: summarize(rows), by_game: byGame, by_format: byFormat };
  },

  /**
   * Recalcula as estatísticas da semana atual (segunda a domingo) a partir das
   * partidas CONFIRMED e persiste-as permanentemente em `player_profiles`.
   * Quando muda a semana, os contadores voltam automaticamente a 0.
   */
  async syncWeeklyStats(userId, conn = db) {
    const [[agg]] = await conn.query(
      `SELECT
         COUNT(*) AS weekly_matches,
         COALESCE(SUM(CASE WHEN mp.result_id = ? THEN 1 ELSE 0 END), 0) AS weekly_wins,
         COALESCE(SUM(CASE WHEN mp.result_id = ? THEN 1 ELSE 0 END), 0) AS weekly_draws,
         DATE_SUB(CURDATE(), INTERVAL WEEKDAY(CURDATE()) DAY) AS week_start
       FROM match_participants mp
       INNER JOIN matches m ON m.id = mp.match_id
       WHERE mp.user_id = ?
         AND ${COUNTED_ROWS_SQL}
         AND ${PLAYED_AT_SQL}
             >= DATE_SUB(CURDATE(), INTERVAL WEEKDAY(CURDATE()) DAY)`,
      [RESULT_WIN, RESULT_DRAW, userId, ...COUNTED_ROWS_PARAMS]
    );

    const weeklyMatches = Number(agg?.weekly_matches || 0);
    const weeklyWins = Number(agg?.weekly_wins || 0);
    const weeklyDraws = Number(agg?.weekly_draws || 0);
    // Empate vale meia vitória (regra combinada pelo grupo)
    const weeklyWinRate = winRate(weeklyWins, weeklyDraws, weeklyMatches);
    const weekStart = agg?.week_start || null;

    try {
      await conn.query(
        `INSERT INTO player_profiles
           (user_id, experience_level_id, presence_status_id, bio,
            weekly_matches_count, weekly_wins_count, weekly_win_rate, stats_week_start)
         VALUES (?, 2, 2, '', ?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE
           weekly_matches_count = VALUES(weekly_matches_count),
           weekly_wins_count = VALUES(weekly_wins_count),
           weekly_win_rate = VALUES(weekly_win_rate),
           stats_week_start = VALUES(stats_week_start)`,
        [userId, weeklyMatches, weeklyWins, weeklyWinRate, weekStart]
      );
    } catch (err) {
      if (err.code !== 'ER_BAD_FIELD_ERROR') throw err;
    }

    return {
      weekly_matches: weeklyMatches,
      weekly_wins: weeklyWins,
      weekly_win_rate: weeklyWinRate,
      week_start: weekStart,
    };
  },

  /**
   * Garante que se já entrámos numa nova semana, as estatísticas semanais
   * gravadas no perfil voltam imediatamente a 0.
   */
  async ensureFreshWeeklyStats(userId) {
    try {
      const [rows] = await db.query(
        `SELECT weekly_matches_count, weekly_wins_count, weekly_win_rate, stats_week_start,
                (stats_week_start IS NULL OR stats_week_start < DATE_SUB(CURDATE(), INTERVAL WEEKDAY(CURDATE()) DAY)) AS needs_reset
         FROM player_profiles
         WHERE user_id = ?
         LIMIT 1`,
        [userId]
      );
      if (!rows.length || rows[0].needs_reset) {
        return PlayerStats.syncWeeklyStats(userId);
      }
      return {
        weekly_matches: Number(rows[0].weekly_matches_count || 0),
        weekly_wins: Number(rows[0].weekly_wins_count || 0),
        weekly_win_rate: Number(rows[0].weekly_win_rate || 0),
        week_start: rows[0].stats_week_start,
      };
    } catch (err) {
      if (err.code === 'ER_BAD_FIELD_ERROR') {
        return PlayerStats.syncWeeklyStats(userId);
      }
      throw err;
    }
  },

  /** Histórico de partidas confirmadas do jogador (+ oponentes ainda por avaliar se for o próprio). */
  async getConfirmedMatchHistory(targetUserId, viewerUserId) {
    const [matches] = await db.query(
      `SELECT m.id, m.game_id, g.name AS game_name, f.name AS format_name,
              m.is_draw, m.winner_id, m.resolved_at, m.finished_at, m.created_at,
              mp.result_id, mp.status_id AS my_participant_status,
              ${PLAYED_AT_SQL} AS played_at
       FROM match_participants mp
       INNER JOIN matches m ON m.id = mp.match_id
       INNER JOIN tcg_games g ON g.id = m.game_id
       INNER JOIN game_formats f ON f.id = m.format_id
       WHERE mp.user_id = ?
         AND ${COUNTED_ROWS_SQL}
       ORDER BY ${PLAYED_AT_SQL} DESC
       LIMIT 30`,
      [targetUserId, ...COUNTED_ROWS_PARAMS]
    );

    if (!matches.length) return [];

    const matchIds = matches.map((m) => m.id);
    const [participants] = await db.query(
      `SELECT mp.match_id, mp.user_id, mp.status_id, u.name, u.username, u.avatar_url
       FROM match_participants mp
       INNER JOIN users u ON u.id = mp.user_id
       WHERE mp.match_id IN (?) AND mp.status_id IN (?, ?)
       ORDER BY u.name ASC`,
      [matchIds, PARTICIPANT_ACCEPTED, PARTICIPANT_ABANDONED]
    );

    const ratedSetByMatch = new Map();
    if (Number(viewerUserId) === Number(targetUserId)) {
      const [ratings] = await db.query(
        `SELECT match_id, rated_id
         FROM match_ratings
         WHERE match_id IN (?) AND rater_id = ?`,
        [matchIds, viewerUserId]
      );
      for (const r of ratings) {
        if (!ratedSetByMatch.has(r.match_id)) ratedSetByMatch.set(r.match_id, new Set());
        ratedSetByMatch.get(r.match_id).add(Number(r.rated_id));
      }
    }

    return matches.map((m) => {
      const others = participants
        .filter((p) => p.match_id === m.id && Number(p.user_id) !== Number(targetUserId))
        .map((p) => ({
          user_id: Number(p.user_id),
          name: p.name,
          username: p.username ?? null,
          avatar_url: p.avatar_url ?? null,
          abandoned: Number(p.status_id) === PARTICIPANT_ABANDONED,
        }));

      const ratedSet = ratedSetByMatch.get(m.id) || new Set();
      const unratedOpponents =
        Number(viewerUserId) === Number(targetUserId)
          ? others.filter((o) => !o.abandoned && !ratedSet.has(o.user_id))
          : [];

      const isWin = Number(m.result_id) === RESULT_WIN;
      const isDraw = Boolean(m.is_draw) || Number(m.result_id) === RESULT_DRAW;

      return {
        id: m.id,
        game_id: m.game_id,
        game_name: m.game_name,
        format_name: m.format_name,
        is_win: isWin,
        is_draw: isDraw,
        result: isDraw ? 'DRAW' : (isWin ? 'WIN' : 'LOSS'),
        played_at: m.played_at || m.resolved_at || m.finished_at || m.created_at,
        // Eu abandonei esta partida (desistência = derrota)
        abandoned: Number(m.my_participant_status) === PARTICIPANT_ABANDONED,
        opponents: others,
        unrated_opponents: unratedOpponents,
      };
    });
  },

  /** Quantas partidas o jogador abandonou (aparece no perfil e nos cartões). */
  async getAbandonedCount(userId, conn = db) {
    try {
      const [[row]] = await conn.query(
        'SELECT COUNT(*) AS total FROM match_participants WHERE user_id = ? AND status_id = ?',
        [userId, PARTICIPANT_ABANDONED]
      );
      return Number(row?.total || 0);
    } catch (err) {
      if (err.code === 'ER_BAD_FIELD_ERROR') return 0;
      throw err;
    }
  },

  /** Avaliações recebidas (0-5 estrelas + comentário) do jogador. */
  async getReviews(targetUserId) {
    let rows;
    try {
      const [res] = await db.query(
        `SELECT mr.match_id, mr.rater_id, mr.stars, mr.comment, mr.created_at,
                u.name AS reviewer_name, u.username AS reviewer_username,
                u.avatar_url AS reviewer_avatar_url
         FROM match_ratings mr
         INNER JOIN users u ON u.id = mr.rater_id
         WHERE mr.rated_id = ?
         ORDER BY mr.created_at DESC
         LIMIT 50`,
        [targetUserId]
      );
      rows = res;
    } catch (err) {
      if (err.code === 'ER_BAD_FIELD_ERROR') {
        const [res] = await db.query(
          `SELECT mr.match_id, mr.rater_id, mr.stars, NULL AS comment, mr.created_at,
                  u.name AS reviewer_name, u.username AS reviewer_username,
                  u.avatar_url AS reviewer_avatar_url
           FROM match_ratings mr
           INNER JOIN users u ON u.id = mr.rater_id
           WHERE mr.rated_id = ?
           ORDER BY mr.created_at DESC
           LIMIT 50`,
          [targetUserId]
        );
        rows = res;
      } else {
        throw err;
      }
    }

    const count = rows.length;
    const sum = rows.reduce((acc, r) => acc + Number(r.stars || 0), 0);
    const average = count > 0 ? Math.round((sum / count) * 10) / 10 : 0.0;

    return {
      rating: average,
      rating_count: count,
      reviews: rows.map((r) => ({
        match_id: r.match_id,
        reviewer_id: r.rater_id,
        reviewer_name: r.reviewer_name,
        reviewer_username: r.reviewer_username ?? null,
        reviewer_avatar_url: r.reviewer_avatar_url ?? null,
        rating: Number(r.stars),
        comment: r.comment ?? '',
        created_at: r.created_at,
      })),
    };
  },

  /** Torneios FINISHED com colocação atribuída pelo organizador. */
  async getFinishedTournaments(targetUserId) {
    try {
      const [rows] = await db.query(
        `SELECT t.id, t.title, t.game_id, g.name AS game_name,
                t.start_time, t.finished_at, tp.placement
         FROM tournament_participants tp
         INNER JOIN tournaments t ON t.id = tp.tournament_id
         INNER JOIN tcg_games g ON g.id = t.game_id
         WHERE tp.user_id = ?
           AND t.status = 'FINISHED'
           AND tp.placement IS NOT NULL
         ORDER BY COALESCE(t.finished_at, t.start_time) DESC
         LIMIT 50`,
        [targetUserId]
      );
      return rows.map((r) => ({
        id: r.id,
        title: r.title,
        game_id: r.game_id,
        game_name: r.game_name,
        date: r.finished_at || r.start_time,
        placement: Number(r.placement),
        result: formatPlacement(r.placement),
      }));
    } catch (err) {
      if (err.code === 'ER_BAD_FIELD_ERROR') {
        return [];
      }
      throw err;
    }
  },
};

module.exports = PlayerStats;
