/**
 * Acesso à BD das conexões entre utilizadores (user_connections).
 * Todas as operações sobre um par (A, B) correm numa transação com o par
 * bloqueado (lockPair), para dois toques seguidos não criarem pedidos repetidos.
 */
const db = require('../config/data_base');

const STATUS_ID = {
  PENDING: 1,
  ACCEPTED: 2,
  DECLINED: 3,
};

const PAIR_SQL = `((uc.requester_id = ? AND uc.addressee_id = ?)
                OR (uc.requester_id = ? AND uc.addressee_id = ?))`;

class Connection {
  static get STATUS_ID() {
    return STATUS_ID;
  }

  /** Bloqueia as duas contas (sempre pela mesma ordem, para não haver deadlocks). */
  static async lockPair(conn, userA, userB) {
    const [rows] = await conn.query(
      'SELECT id FROM users WHERE id IN (?, ?) ORDER BY id FOR UPDATE',
      [userA, userB]
    );
    return rows.length;
  }

  /**
   * Relação "atual" entre dois utilizadores, em qualquer direção.
   * Uma conexão ACEITE ganha sempre a um pedido PENDENTE repetido, e um
   * pendente ganha a um RECUSADO antigo.
   */
  static async findLatestBetween(userA, userB, conn = db) {
    const [rows] = await conn.query(
      `SELECT uc.id, uc.requester_id, uc.addressee_id, uc.status_id,
              cs.code AS status_code, uc.created_at, uc.updated_at
       FROM user_connections uc
       INNER JOIN connection_statuses cs ON cs.id = uc.status_id
       WHERE ${PAIR_SQL}
       ORDER BY (uc.status_id = ${STATUS_ID.ACCEPTED}) DESC,
                (uc.status_id = ${STATUS_ID.PENDING}) DESC,
                uc.id DESC
       LIMIT 1`,
      [userA, userB, userB, userA]
    );
    return rows[0] || null;
  }

  static async createPending(requesterId, addresseeId, conn = db) {
    const [result] = await conn.query(
      `INSERT INTO user_connections (requester_id, addressee_id, status_id)
       VALUES (?, ?, ?)`,
      [requesterId, addresseeId, STATUS_ID.PENDING]
    );
    return result.insertId;
  }

  static async updateStatus(connectionId, statusId, conn = db) {
    await conn.query('UPDATE user_connections SET status_id = ? WHERE id = ?', [
      statusId,
      connectionId,
    ]);
  }

  static async findById(connectionId, conn = db, { forUpdate = false } = {}) {
    const [rows] = await conn.query(
      `SELECT id, requester_id, addressee_id, status_id
       FROM user_connections WHERE id = ? ${forUpdate ? 'FOR UPDATE' : ''}`,
      [connectionId]
    );
    return rows[0] || null;
  }

  /** Apaga pedidos pendentes repetidos do par (fica só a linha `keepId`). */
  static async deleteOtherPending(userA, userB, keepId, conn = db) {
    await conn.query(
      `DELETE uc FROM user_connections uc
       WHERE ${PAIR_SQL} AND uc.status_id = ? AND uc.id <> ?`,
      [userA, userB, userB, userA, STATUS_ID.PENDING, keepId]
    );
  }

  /** Utilizadores conectados (ACEITE) com :userId — sem repetidos. */
  static async listAcceptedByUserId(userId) {
    const [rows] = await db.query(
      `SELECT
          MIN(uc.id) AS connection_id,
          u.id,
          u.name,
          u.username,
          u.avatar_url,
          u.account_type_id,
          MAX(pp.bio) AS bio,
          MAX(uc.updated_at) AS connected_at
       FROM user_connections uc
       INNER JOIN users u
         ON u.id = IF(uc.requester_id = ?, uc.addressee_id, uc.requester_id)
       LEFT JOIN players pp ON pp.user_id = u.id
       WHERE uc.status_id = ?
         AND (uc.requester_id = ? OR uc.addressee_id = ?)
       GROUP BY u.id, u.name, u.username, u.avatar_url, u.account_type_id
       ORDER BY u.name ASC`,
      [userId, STATUS_ID.ACCEPTED, userId, userId]
    );
    return rows;
  }

  /**
   * Pedidos recebidos à espera de resposta: um por pessoa (o mais recente) e
   * nunca de quem já é conexão.
   */
  static async listPendingReceived(userId) {
    const [rows] = await db.query(
      `SELECT
          uc.id AS connection_id,
          uc.created_at,
          u.id AS user_id,
          u.name,
          u.username,
          u.avatar_url,
          u.account_type_id
       FROM user_connections uc
       INNER JOIN users u ON u.id = uc.requester_id
       WHERE uc.addressee_id = ?
         AND uc.status_id = ?
         AND uc.id = (SELECT MAX(x.id) FROM user_connections x
                      WHERE x.requester_id = uc.requester_id
                        AND x.addressee_id = uc.addressee_id
                        AND x.status_id = ?)
         AND NOT EXISTS (SELECT 1 FROM user_connections a
                         WHERE a.status_id = ?
                           AND ((a.requester_id = uc.requester_id AND a.addressee_id = uc.addressee_id)
                             OR (a.requester_id = uc.addressee_id AND a.addressee_id = uc.requester_id)))
       ORDER BY uc.created_at DESC`,
      [userId, STATUS_ID.PENDING, STATUS_ID.PENDING, STATUS_ID.ACCEPTED]
    );
    return rows;
  }

  /** Remove a conexão ou o pedido pendente entre dois utilizadores. */
  static async removeBetween(userA, userB) {
    await db.query(
      `DELETE uc FROM user_connections uc
       WHERE ${PAIR_SQL} AND uc.status_id IN (?, ?)`,
      [userA, userB, userB, userA, STATUS_ID.PENDING, STATUS_ID.ACCEPTED]
    );
  }
}

module.exports = Connection;
