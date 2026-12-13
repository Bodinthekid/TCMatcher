/**
 * Acesso à BD das conexões entre utilizadores (user_connections).
 */
const db = require('../config/data_base');

const STATUS_ID = {
  PENDING: 1,
  ACCEPTED: 2,
  DECLINED: 3,
};

class Connection {
  static get STATUS_ID() {
    return STATUS_ID;
  }

  // Busca a relação mais recente entre dois utilizadores (em qualquer direção)
  static async findLatestBetween(userA, userB) {
    const [rows] = await db.query(
      `SELECT
          uc.id,
          uc.requester_id,
          uc.addressee_id,
          uc.status_id,
          cs.code AS status_code,
          uc.created_at,
          uc.updated_at
       FROM user_connections uc
       INNER JOIN connection_statuses cs ON cs.id = uc.status_id
       WHERE (uc.requester_id = ? AND uc.addressee_id = ?)
          OR (uc.requester_id = ? AND uc.addressee_id = ?)
       ORDER BY uc.id DESC
       LIMIT 1`,
      [userA, userB, userB, userA]
    );
    return rows[0] || null;
  }

  // Cria um novo pedido pendente (status_id = 1)
  static async createPending(requesterId, addresseeId) {
    const [result] = await db.query(
      `INSERT INTO user_connections (requester_id, addressee_id, status_id)
       VALUES (?, ?, ?)`,
      [requesterId, addresseeId, STATUS_ID.PENDING]
    );
    return result.insertId;
  }

  // Atualiza o estado de um pedido/conexão pelo ID
  static async updateStatus(connectionId, statusId) {
    await db.query(
      `UPDATE user_connections
       SET status_id = ?
       WHERE id = ?`,
      [statusId, connectionId]
    );
  }

  // Busca conexão por ID
  static async findById(connectionId) {
    const [rows] = await db.query(
      `SELECT id, requester_id, addressee_id, status_id
       FROM user_connections
       WHERE id = ?`,
      [connectionId]
    );
    return rows[0] || null;
  }

  // Lista todos os utilizadores conectados (status_id = 2 ACCEPTED) com :userId
  static async listAcceptedByUserId(userId) {
    const [rows] = await db.query(
      `SELECT
          uc.id AS connection_id,
          u.id,
          u.name,
          u.username,
          u.avatar_url,
          u.account_type_id,
          pp.bio,
          uc.updated_at AS connected_at
       FROM user_connections uc
       INNER JOIN users u
         ON u.id = IF(uc.requester_id = ?, uc.addressee_id, uc.requester_id)
       LEFT JOIN players pp ON pp.user_id = u.id
       WHERE uc.status_id = ?
         AND (uc.requester_id = ? OR uc.addressee_id = ?)
       ORDER BY u.name ASC`,
      [userId, STATUS_ID.ACCEPTED, userId, userId]
    );
    return rows;
  }

  // Lista pedidos recebidos pendentes (status_id = 1 PENDING) para o utilizador autenticado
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
       ORDER BY uc.created_at DESC`,
      [userId, STATUS_ID.PENDING]
    );
    return rows;
  }

  // Remove relação ativa ou pendente entre dois utilizadores
  static async removeBetween(userA, userB) {
    await db.query(
      `DELETE FROM user_connections
       WHERE ((requester_id = ? AND addressee_id = ?)
           OR (requester_id = ? AND addressee_id = ?))
         AND status_id IN (?, ?)`,
      [userA, userB, userB, userA, STATUS_ID.PENDING, STATUS_ID.ACCEPTED]
    );
  }
}

module.exports = Connection;