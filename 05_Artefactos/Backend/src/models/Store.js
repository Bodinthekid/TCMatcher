/**
 * Acesso à BD das lojas: perfil (stores + users), edição, banner, ligação a uma
 * loja do Google, estado de verificação, lojas por perto, torneios e avaliações.
 */
const db = require('../config/data_base');

const STORE_ACCOUNT_TYPE_ID = 2;

/** Colunas do perfil público de uma loja (stores + users). */
const PROFILE_SELECT = `
  SELECT s.user_id AS store_id, s.user_id, s.store_name, s.address, s.phone,
         s.opening_hours, s.bio, s.banner_url, s.website, s.tables_count,
         s.google_place_id, s.status,
         u.name AS owner_name, u.username, u.avatar_url,
         u.latitude, u.longitude
  FROM stores s
  JOIN users u ON s.user_id = u.id
`;

class Store {
  static STORE_ACCOUNT_TYPE_ID = STORE_ACCOUNT_TYPE_ID;

  // -------------------------------------------------------------------------
  // Criar / ler
  // -------------------------------------------------------------------------

  static async create({ user_id, store_map_id = null, store_name, address, phone, opening_hours, status = 'pending' }) {
    const [result] = await db.execute(
      `INSERT INTO stores (user_id, store_map_id, store_name, address, phone, opening_hours, status)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [user_id, store_map_id, store_name, address, phone ?? null, opening_hours ?? null, status]
    );
    // A PK de stores é o próprio user_id (subclasse de users)
    return result.affectedRows > 0 ? user_id : null;
  }

  /** Dados da loja de um utilizador (sem email, para poder ser público). */
  static async findByUserId(user_id) {
    const [rows] = await db.query(`${PROFILE_SELECT} WHERE s.user_id = ? LIMIT 1`, [user_id]);
    return rows[0] || null;
  }

  static async findAll() {
    const [rows] = await db.query(`${PROFILE_SELECT} ORDER BY s.store_name`);
    return rows;
  }

  static async isStoreAccount(userId) {
    const [rows] = await db.query('SELECT account_type_id FROM users WHERE id = ? LIMIT 1', [userId]);
    return Number(rows[0]?.account_type_id) === STORE_ACCOUNT_TYPE_ID;
  }

  // -------------------------------------------------------------------------
  // Atualizar
  // -------------------------------------------------------------------------

  /** Atualiza (ou cria) a loja do utilizador. `fields` já vem validado. */
  static async upsertProfile(userId, fields, { avatarUrl, latitude, longitude, username } = {}) {
    const conn = await db.getConnection();
    try {
      await conn.beginTransaction();
      const [existing] = await conn.query('SELECT user_id FROM stores WHERE user_id = ? FOR UPDATE', [userId]);
      const cols = ['store_name', 'address', 'phone', 'opening_hours', 'bio', 'website', 'tables_count', 'banner_url'];
      if (existing.length) {
        const sets = cols.filter((c) => fields[c] !== undefined);
        if (sets.length) {
          await conn.query(
            `UPDATE stores SET ${sets.map((c) => `${c} = ?`).join(', ')} WHERE user_id = ?`,
            [...sets.map((c) => fields[c]), userId]
          );
        }
      } else {
        await conn.query(
          `INSERT INTO stores (user_id, store_name, address, phone, opening_hours, bio, website, tables_count, banner_url, status)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending')`,
          [
            userId,
            fields.store_name,
            fields.address,
            fields.phone ?? null,
            fields.opening_hours ?? null,
            fields.bio ?? null,
            fields.website ?? null,
            fields.tables_count ?? 0,
            fields.banner_url ?? null,
          ]
        );
      }

      const userSets = [];
      const userParams = [];
      if (fields.store_name !== undefined) { userSets.push('name = ?'); userParams.push(fields.store_name); }
      if (username !== undefined) { userSets.push('username = ?'); userParams.push(username); }
      if (avatarUrl !== undefined) { userSets.push('avatar_url = ?'); userParams.push(avatarUrl); }
      if (latitude !== undefined && longitude !== undefined) {
        userSets.push('latitude = ?', 'longitude = ?');
        userParams.push(latitude, longitude);
      }
      if (userSets.length) {
        await conn.query(`UPDATE users SET ${userSets.join(', ')} WHERE id = ?`, [...userParams, userId]);
      }

      await conn.commit();
    } catch (err) {
      await conn.rollback();
      throw err;
    } finally {
      conn.release();
    }
  }

  static async isUsernameTaken(username, exceptUserId) {
    const [rows] = await db.query(
      'SELECT id FROM users WHERE username = ? AND id <> ? LIMIT 1',
      [username, exceptUserId]
    );
    return rows.length > 0;
  }

  static async setBanner(userId, bannerUrl) {
    const [rows] = await db.query('SELECT banner_url FROM stores WHERE user_id = ?', [userId]);
    if (!rows.length) return { found: false };
    await db.query('UPDATE stores SET banner_url = ? WHERE user_id = ?', [bannerUrl, userId]);
    return { found: true, old: rows[0].banner_url };
  }

  // -------------------------------------------------------------------------
  // Google Maps: reivindicar uma loja do mapa
  // -------------------------------------------------------------------------

  /**
   * Liga a conta de loja a um sítio do Google Maps. O sítio só pode ter um dono.
   * Fica 'pending' até um administrador aprovar.
   */
  static async claimPlace(userId, { placeId, name, address, lat, lon }) {
    const conn = await db.getConnection();
    try {
      await conn.beginTransaction();
      const [owners] = await conn.query(
        'SELECT user_id FROM stores WHERE google_place_id = ? FOR UPDATE',
        [placeId]
      );
      if (owners.length && Number(owners[0].user_id) !== Number(userId)) {
        await conn.rollback();
        return { status: 'taken' };
      }
      const [mine] = await conn.query('SELECT user_id FROM stores WHERE user_id = ? FOR UPDATE', [userId]);
      if (mine.length) {
        await conn.query(
          `UPDATE stores SET google_place_id = ?, store_name = COALESCE(?, store_name),
                  address = COALESCE(?, address), status = 'pending'
           WHERE user_id = ?`,
          [placeId, name, address, userId]
        );
      } else {
        await conn.query(
          `INSERT INTO stores (user_id, store_name, address, google_place_id, status)
           VALUES (?, ?, ?, ?, 'pending')`,
          [userId, name || 'Store', address || 'Address not specified', placeId]
        );
      }
      if (Number.isFinite(lat) && Number.isFinite(lon)) {
        await conn.query('UPDATE users SET latitude = ?, longitude = ? WHERE id = ?', [lat, lon, userId]);
      }
      await conn.commit();
      return { status: 'claimed' };
    } catch (err) {
      await conn.rollback();
      throw err;
    } finally {
      conn.release();
    }
  }

  static async setStatus(userId, status) {
    const [res] = await db.query('UPDATE stores SET status = ? WHERE user_id = ?', [status, userId]);
    return res.affectedRows > 0;
  }

  static async findPending() {
    const [rows] = await db.query(`${PROFILE_SELECT} WHERE s.status = 'pending' ORDER BY s.user_id`);
    return rows;
  }

  /** Lojas registadas (não recusadas) dos sítios do Google indicados. */
  static async findByPlaceIds(placeIds) {
    if (!placeIds.length) return [];
    const [rows] = await db.query(
      `${PROFILE_SELECT} WHERE s.google_place_id IN (?) AND COALESCE(s.status, 'pending') <> 'rejected'`,
      [placeIds]
    );
    return rows;
  }

  /** Lojas registadas (não recusadas), com localização, numa caixa à volta de (lat, lon). */
  static async findRegisteredNear(lat, lon, radiusMeters) {
    const dLat = radiusMeters / 111320;
    const cosLat = Math.cos((lat * Math.PI) / 180);
    const dLon = radiusMeters / (111320 * Math.max(Math.abs(cosLat), 1e-6));
    const [rows] = await db.query(
      `${PROFILE_SELECT}
       WHERE COALESCE(s.status, 'pending') <> 'rejected'
         AND u.latitude BETWEEN ? AND ? AND u.longitude BETWEEN ? AND ?`,
      [lat - dLat, lat + dLat, lon - dLon, lon + dLon]
    );
    return rows;
  }

  // -------------------------------------------------------------------------
  // Torneios da loja
  // -------------------------------------------------------------------------

  /** Torneios públicos da loja (próximos primeiro; depois os últimos terminados). */
  static async findTournaments(storeUserId, { includePrivate = false } = {}) {
    const [rows] = await db.query(
      `SELECT t.id, t.title, t.game_id, g.name AS game_name, t.start_time, t.max_slots,
              t.entry_fee, t.is_private, t.status, tt.code AS type_code,
              COUNT(tp.user_id) AS registered_count
       FROM tournaments t
       JOIN tcg_games g ON g.id = t.game_id
       JOIN tournament_types tt ON tt.id = t.type_id
       LEFT JOIN tournament_participants tp ON tp.tournament_id = t.id
       WHERE t.organizer_id = ? ${includePrivate ? '' : 'AND t.is_private = 0'}
       GROUP BY t.id
       ORDER BY (t.status = 'FINISHED') ASC,
                CASE WHEN t.status = 'FINISHED' THEN NULL ELSE t.start_time END ASC,
                t.start_time DESC
       LIMIT 30`,
      [storeUserId]
    );
    return rows;
  }

  static async countPlayersHosted(storeUserId) {
    const [rows] = await db.query(
      `SELECT COUNT(DISTINCT tp.user_id) AS total
       FROM tournament_participants tp
       JOIN tournaments t ON t.id = tp.tournament_id
       WHERE t.organizer_id = ?`,
      [storeUserId]
    );
    return Number(rows[0]?.total) || 0;
  }

  // -------------------------------------------------------------------------
  // Avaliações
  // -------------------------------------------------------------------------

  static async getReviews(storeUserId, limit = 50) {
    const [rows] = await db.query(
      `SELECT sr.rater_id AS reviewer_id, sr.stars AS rating, sr.comment, sr.updated_at AS created_at,
              u.name AS reviewer_name, u.username AS reviewer_username,
              u.avatar_url AS reviewer_avatar_url
       FROM store_ratings sr
       JOIN users u ON u.id = sr.rater_id
       WHERE sr.store_user_id = ?
       ORDER BY sr.updated_at DESC
       LIMIT ?`,
      [storeUserId, limit]
    );
    const [agg] = await db.query(
      'SELECT COUNT(*) AS total, AVG(stars) AS average FROM store_ratings WHERE store_user_id = ?',
      [storeUserId]
    );
    const total = Number(agg[0]?.total) || 0;
    const average = total ? Math.round(Number(agg[0].average) * 10) / 10 : 0;
    return { rating: average, rating_count: total, reviews: rows };
  }

  /**
   * Último torneio TERMINADO desta loja em que o jogador participou
   * (é o que dá direito a avaliar a loja). null se nunca jogou lá.
   */
  static async findRatableTournament(storeUserId, raterId) {
    const [rows] = await db.query(
      `SELECT t.id, t.title
       FROM tournaments t
       JOIN tournament_participants tp ON tp.tournament_id = t.id
       WHERE t.organizer_id = ? AND tp.user_id = ? AND t.status = 'FINISHED'
       ORDER BY t.finished_at DESC, t.start_time DESC
       LIMIT 1`,
      [storeUserId, raterId]
    );
    return rows[0] || null;
  }

  static async findMyRating(storeUserId, raterId) {
    const [rows] = await db.query(
      'SELECT stars, comment FROM store_ratings WHERE store_user_id = ? AND rater_id = ? LIMIT 1',
      [storeUserId, raterId]
    );
    return rows[0] || null;
  }

  static async upsertRating({ storeUserId, raterId, tournamentId, stars, comment }) {
    const [res] = await db.query(
      `INSERT INTO store_ratings (store_user_id, rater_id, tournament_id, stars, comment)
       VALUES (?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE tournament_id = VALUES(tournament_id), stars = VALUES(stars),
                               comment = VALUES(comment)`,
      [storeUserId, raterId, tournamentId, stars, comment || null]
    );
    return res.affectedRows === 1 ? 'created' : 'updated';
  }

  // -------------------------------------------------------------------------
  // Jogadores por perto da loja (para o ecrã inicial da loja)
  // -------------------------------------------------------------------------

  /**
   * Jogadores com localização recente perto da loja. As localizações já estão
   * guardadas aproximadas (células de 500 m) e só devolvemos a distância
   * arredondada — nunca coordenadas.
   */
  static async findPlayersNear(lat, lon, radiusMeters, { maxAgeMinutes = 30, limit = 60 } = {}) {
    const dLat = radiusMeters / 111320;
    const cosLat = Math.cos((lat * Math.PI) / 180);
    const dLon = radiusMeters / (111320 * Math.max(Math.abs(cosLat), 1e-6));
    const [rows] = await db.query(
      `SELECT pl.user_id, pl.lat, pl.lon, pl.game, pl.presence_mode,
              u.name, u.username, u.avatar_url,
              pp.presence_status_id, ps.name AS status_name,
              pls.code AS play_style_code
       FROM player_locations pl
       JOIN users u ON u.id = pl.user_id
       JOIN players pp ON pp.user_id = pl.user_id
       LEFT JOIN presence_statuses ps ON ps.id = pp.presence_status_id
       LEFT JOIN play_styles pls ON pls.id = pl.play_style_id
       WHERE pl.updated_at > (NOW() - INTERVAL ? MINUTE)
         AND pl.lat BETWEEN ? AND ? AND pl.lon BETWEEN ? AND ?
         AND COALESCE(pp.presence_status_id, 1) <> 3
         AND pp.is_visible = 1
       LIMIT ?`,
      [maxAgeMinutes, lat - dLat, lat + dLat, lon - dLon, lon + dLon, limit]
    );
    return rows;
  }

  static async findGamesOf(userIds) {
    if (!userIds.length) return [];
    const [rows] = await db.query(
      `SELECT pg.user_id, g.id, g.name
       FROM player_games pg JOIN tcg_games g ON g.id = pg.game_id
       WHERE pg.user_id IN (?) ORDER BY g.id`,
      [userIds]
    );
    return rows;
  }
}

module.exports = Store;
