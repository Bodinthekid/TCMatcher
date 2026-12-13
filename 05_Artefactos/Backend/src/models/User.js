/**
 * Acesso à BD da tabela users (superclasse): criar conta, procurar por email/id.
 */
const db = require('../config/data_base');

class User {
  // Criar uma nova conta de utilizador usando account_type_id (por defeito 1 = PLAYER)
  // Contas de jogador ficam logo com a linha em `players` (subclasse).
  static async create({ name, email, password, account_type_id = 1, latitude, longitude }) {
    const conn = await db.getConnection();
    try {
      await conn.beginTransaction();
      const [result] = await conn.execute(
        `INSERT INTO users (name, email, password, account_type_id, latitude, longitude)
         VALUES (?, ?, ?, ?, ?, ?)`,
        [name, email, password, account_type_id, latitude ?? null, longitude ?? null]
      );
      if (Number(account_type_id) === 1) {
        await conn.execute('INSERT INTO players (user_id) VALUES (?)', [result.insertId]);
      }
      await conn.commit();
      return result.insertId;
    } catch (error) {
      await conn.rollback();
      throw error;
    } finally {
      conn.release();
    }
  }

  // Listar todos os utilizadores com JOIN para trazer o código legível do tipo de conta
  static async findAll() {
    const sql = `
      SELECT u.id, u.name, u.email, at.code as account_type, u.created_at 
      FROM users u
      JOIN account_types at ON u.account_type_id = at.id
    `;
    const [rows] = await db.execute(sql);
    return rows;
  }

  // Buscar utilizador por Email (Autenticação / Login) com JOIN
  static async findByEmail(email) {
    const sql = `
      SELECT u.*, at.code as account_type 
      FROM users u
      JOIN account_types at ON u.account_type_id = at.id
      WHERE u.email = ?
    `;
    const [rows] = await db.execute(sql, [email]);
    return rows[0];
  }

  // Buscar utilizador por ID com JOIN
  static async findById(id) {
    const sql = `
      SELECT u.id, u.name, u.email, at.code as account_type,
             u.latitude, u.longitude, p.visibility_radius_km, p.is_visible, u.created_at
      FROM users u
      JOIN account_types at ON u.account_type_id = at.id
      LEFT JOIN players p ON p.user_id = u.id
      WHERE u.id = ?
    `;
    const [rows] = await db.execute(sql, [id]);
    return rows[0];
  }

  // Atualizar coordenadas GPS e estado no mapa
  // (is_visible é atributo de players; só se aplica a contas de jogador)
  static async updateLocation(id, latitude, longitude, is_visible = 1) {
    const [result] = await db.execute(
      'UPDATE users SET latitude = ?, longitude = ? WHERE id = ?',
      [latitude ?? null, longitude ?? null, id]
    );
    await db.execute('UPDATE players SET is_visible = ? WHERE user_id = ?', [is_visible ? 1 : 0, id]);
    return result.affectedRows > 0;
  }

  // Procurar jogadores próximos usando o ID do tipo de conta (1 = PLAYER)
  static async findNearbyPlayers(latitude, longitude, radiusKm) {
    const sql = `
      SELECT u.id, u.name, u.email, u.latitude, u.longitude,
        (6371 * acos(LEAST(1, GREATEST(-1, cos(radians(?)) * cos(radians(u.latitude)) * cos(radians(u.longitude) - radians(?)) + sin(radians(?)) * sin(radians(u.latitude)))))) AS distance
      FROM users u
      JOIN players p ON p.user_id = u.id
      WHERE p.is_visible = 1
      HAVING distance <= ?
      ORDER BY distance ASC
    `;
    const [rows] = await db.execute(sql, [latitude, longitude, latitude, radiusKm]);
    return rows;
  }
}

module.exports = User;