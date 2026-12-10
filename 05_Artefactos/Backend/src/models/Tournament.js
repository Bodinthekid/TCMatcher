const db = require('../config/data_base');
const crypto = require('crypto');

class Tournament {
  // Criar um torneio (Casual ou Oficial)
  static async create({
    organizer_id,
    type_id, // 1 = OFFICIAL, 2 = CASUAL
    game_id,
    title,
    description,
    location_name,
    latitude,
    longitude,
    start_time,
    max_slots = 16,
    entry_fee = 0.00,
    is_private = 0
  }) {
    // Se for privado, geramos um token único para o link de convite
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
      is_private,
      invite_token
    ]);

    return { tournamentId: result.insertId, invite_token };
  }

  // Listar torneios públicos próximos ou gerais
  static async findAllPublic() {
    const sql = `
      SELECT t.*, u.name as organizer_name, tg.name as game_name, tt.code as type_code
      FROM tournaments t
      JOIN users u ON t.organizer_id = u.id
      JOIN tcg_games tg ON t.game_id = tg.id
      JOIN tournament_types tt ON t.type_id = tt.id
      WHERE t.is_private = 0
      ORDER BY t.start_time ASC
    `;
    const [rows] = await db.execute(sql);
    return rows;
  }

  // Buscar todos os torneios (públicos e privados)
  static async findAll() {
    const sql = `
      SELECT t.*, u.name as organizer_name, tg.name as game_name, tt.code as type_code
      FROM tournaments t
      JOIN users u ON t.organizer_id = u.id
      JOIN tcg_games tg ON t.game_id = tg.id
      JOIN tournament_types tt ON t.type_id = tt.id
      ORDER BY t.start_time ASC
    `;
    const [rows] = await db.execute(sql);
    return rows;
  }

  // Listar torneios privados
  static async findAllPrivate() {
    const sql = `
      SELECT t.*, u.name as organizer_name, tg.name as game_name, tt.code as type_code
      FROM tournaments t
      JOIN users u ON t.organizer_id = u.id
      JOIN tcg_games tg ON t.game_id = tg.id
      JOIN tournament_types tt ON t.type_id = tt.id
      WHERE t.is_private = 1
      ORDER BY t.start_time ASC
    `;
    const [rows] = await db.execute(sql);
    return rows;
  }

  // 🛠️ Atualizar dados de um torneio existente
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
      id
    ]);
    return result.affectedRows > 0;
  }

  // 🗑️ Apagar um torneio por ID
  static async delete(id) {
    const sql = `DELETE FROM tournaments WHERE id = ?`;
    const [result] = await db.execute(sql, [id]);
    return result.affectedRows > 0;
  }

  // 🤝 Juntar-se a um torneio (Inscrever um utilizador)
  static async join(tournamentId, userId) {
    const sql = `
      INSERT IGNORE INTO tournament_participants (tournament_id, user_id)
      VALUES (?, ?)
    `;
    const [result] = await db.execute(sql, [tournamentId, userId]);
    return result.affectedRows > 0;
  }

  // 👥 Listar todos os participantes inscritos num torneio
  static async findParticipants(tournamentId) {
    // Faz JOIN com `users` e `account_types` (e LEFT JOIN com `player_profiles`
    // caso o utilizador tenha bio/nível) para retornar os inscritos ordenados
    // pela data de entrada no torneio.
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

  // Buscar todos os torneios (públicos e privados) com contagem de inscritos
  static async findAll() {
    const sql = `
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
      GROUP BY t.id
      ORDER BY t.start_time ASC
    `;
    const [rows] = await db.execute(sql);
    return rows;
  }

}

module.exports = Tournament;