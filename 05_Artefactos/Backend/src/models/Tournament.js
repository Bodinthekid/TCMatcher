const db = require('../config/data_base');
const crypto = require('crypto');

const TOURNAMENT_BASE_SELECT = `
  SELECT
    t.*,
    u.name AS organizer_name,
    tg.name AS game_name,
    tt.code AS type_code,
    COUNT(tp.user_id) AS registered_count
  FROM tournaments t
  JOIN users u ON t.organizer_id = u.id
  JOIN tcg_games tg ON t.game_id = tg.id
  JOIN tournament_types tt ON t.type_id = tt.id
  LEFT JOIN tournament_participants tp ON tp.tournament_id = t.id
`;

class Tournament {
  static async create({
    organizer_id,
    type_id,
    game_id,
    title,
    description,
    location_name,
    latitude,
    longitude,
    start_time,
    max_slots = 16,
    entry_fee = 0.00,
    is_private = 0,
  }) {
    const invite_token = is_private ? crypto.randomBytes(16).toString('hex') : null;

    const sql = `
      INSERT INTO tournaments
      (organizer_id, type_id, game_id, title, description, location_name, latitude, longitude, start_time, max_slots, entry_fee, is_private, invite_token)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `;

    const [result] = await db.execute(sql, [
      organizer_id,
      type_id,
      game_id,
      title,
      description ?? null,
      location_name ?? null,
      latitude ?? null,
      longitude ?? null,
      start_time,
      max_slots,
      entry_fee,
      is_private ? 1 : 0,
      invite_token,
    ]);

    return { tournamentId: result.insertId, invite_token };
  }

  static async findById(id) {
    const [rows] = await db.execute(
      `SELECT * FROM tournaments WHERE id = ? LIMIT 1`,
      [id]
    );
    return rows[0] || null;
  }

  static async findAll() {
    const sql = `
      ${TOURNAMENT_BASE_SELECT}
      GROUP BY t.id
      ORDER BY t.start_time ASC
    `;
    const [rows] = await db.execute(sql);
    return rows;
  }

  static async findAllPublic() {
    const sql = `
      ${TOURNAMENT_BASE_SELECT}
      WHERE t.is_private = 0
      GROUP BY t.id
      ORDER BY t.start_time ASC
    `;
    const [rows] = await db.execute(sql);
    return rows;
  }

  static async findAllPrivate() {
    const sql = `
      ${TOURNAMENT_BASE_SELECT}
      WHERE t.is_private = 1
      GROUP BY t.id
      ORDER BY t.start_time ASC
    `;
    const [rows] = await db.execute(sql);
    return rows;
  }

  static async update(id, { title, description, location_name }) {
    const sql = `
      UPDATE tournaments
      SET title = ?, description = ?, location_name = ?
      WHERE id = ?
    `;
    const [result] = await db.execute(sql, [
      title,
      description ?? null,
      location_name ?? null,
      id,
    ]);
    return result.affectedRows > 0;
  }

  static async delete(id) {
    const sql = `DELETE FROM tournaments WHERE id = ?`;
    const [result] = await db.execute(sql, [id]);
    return result.affectedRows > 0;
  }

  /**
   * Inscreve um utilizador num torneio garantindo atomicamente que ainda há vagas.
   * Devolve: 'joined' | 'already_joined' | 'full' | 'not_found'
   */
  static async join(tournamentId, userId) {
    const conn = await db.getConnection();
    try {
      await conn.beginTransaction();

      const [tRows] = await conn.execute(
        'SELECT id, max_slots FROM tournaments WHERE id = ? FOR UPDATE',
        [tournamentId]
      );
      if (!tRows.length) {
        await conn.rollback();
        return 'not_found';
      }

      const maxSlots = Number(tRows[0].max_slots) || 0;

      const [existing] = await conn.execute(
        'SELECT 1 FROM tournament_participants WHERE tournament_id = ? AND user_id = ? LIMIT 1',
        [tournamentId, userId]
      );
      if (existing.length > 0) {
        await conn.rollback();
        return 'already_joined';
      }

      const [countRows] = await conn.execute(
        'SELECT COUNT(*) AS total FROM tournament_participants WHERE tournament_id = ?',
        [tournamentId]
      );
      const currentCount = Number(countRows[0].total);
      if (maxSlots > 0 && currentCount >= maxSlots) {
        await conn.rollback();
        return 'full';
      }

      await conn.execute(
        'INSERT INTO tournament_participants (tournament_id, user_id) VALUES (?, ?)',
        [tournamentId, userId]
      );

      await conn.commit();
      return 'joined';
    } catch (error) {
      await conn.rollback();
      throw error;
    } finally {
      conn.release();
    }
  }

  static async findParticipants(tournamentId) {
    const sql = `
      SELECT
        tp.id AS registration_id,
        tp.tournament_id,
        tp.user_id,
        tp.joined_at,
        u.name,
        u.username,
        u.avatar_url,
        u.account_type_id,
        at.code AS account_type_code,
        pp.experience_level_id,
        el.code AS experience_level_code,
        pp.bio
      FROM tournament_participants tp
      JOIN users u ON tp.user_id = u.id
      LEFT JOIN account_types at ON u.account_type_id = at.id
      LEFT JOIN player_profiles pp ON pp.user_id = u.id
      LEFT JOIN experience_levels el ON pp.experience_level_id = el.id
      WHERE tp.tournament_id = ?
      ORDER BY tp.joined_at ASC, u.name ASC
    `;
    const [rows] = await db.execute(sql, [tournamentId]);
    return rows;
  }
}

module.exports = Tournament;
