/**
 * Acesso à BD das notificações (criar uma ou várias, listar e marcar como lidas).
 */
const db = require('../config/data_base');

const TYPE = Object.freeze({
  GENERAL: 1,
  CONNECTION: 2,
  MATCH: 3,
  TOURNAMENT: 4,
  REVIEW: 5,
});

const Notification = {
  TYPE,

  async create(
    { userId, typeId = TYPE.GENERAL, title, subtitle, actionType = null, referenceId = null },
    conn = db
  ) {
    if (!userId || !title) return null;
    try {
      const [result] = await conn.query(
        `INSERT INTO notifications (user_id, type_id, title, subtitle, action_type, reference_id, is_read)
         VALUES (?, ?, ?, ?, ?, ?, 0)`,
        [
          Number(userId),
          Number(typeId),
          String(title).slice(0, 150),
          String(subtitle || '').slice(0, 255),
          actionType ? String(actionType).slice(0, 40) : null,
          referenceId !== null && referenceId !== undefined ? Number(referenceId) : null,
        ]
      );
      return result.insertId;
    } catch (err) {
      // Fallback caso a BD ainda não tenha sido migrada com action_type/reference_id
      if (err.code === 'ER_BAD_FIELD_ERROR') {
        try {
          const [res2] = await conn.query(
            `INSERT INTO notifications (user_id, type_id, title, subtitle, is_read)
             VALUES (?, ?, ?, ?, 0)`,
            [
              Number(userId),
              Number(typeId),
              String(title).slice(0, 150),
              String(subtitle || '').slice(0, 255),
            ]
          );
          return res2.insertId;
        } catch (err2) {
          console.error('Error creating notification (fallback):', err2.message);
          return null;
        }
      }
      console.error('Error creating notification:', err.message);
      return null;
    }
  },

  async createMany(items, conn = db) {
    if (!Array.isArray(items) || items.length === 0) return;
    for (const item of items) {
      await Notification.create(item, conn);
    }
  },

  async findForUser(userId) {
    try {
      const [rows] = await db.query(
        `SELECT n.id, nt.code AS type, n.title, n.subtitle,
                n.action_type, n.reference_id, n.is_read, n.created_at
         FROM notifications n
         JOIN notification_types nt ON nt.id = n.type_id
         WHERE n.user_id = ?
           AND n.created_at >= DATE_SUB(NOW(), INTERVAL 30 DAY)
         ORDER BY n.created_at DESC, n.id DESC`,
        [userId]
      );
      return rows;
    } catch (err) {
      if (err.code === 'ER_BAD_FIELD_ERROR') {
        const [rows] = await db.query(
          `SELECT n.id, nt.code AS type, n.title, n.subtitle,
                  NULL AS action_type, NULL AS reference_id, n.is_read, n.created_at
           FROM notifications n
           JOIN notification_types nt ON nt.id = n.type_id
           WHERE n.user_id = ?
             AND n.created_at >= DATE_SUB(NOW(), INTERVAL 30 DAY)
           ORDER BY n.created_at DESC, n.id DESC`,
          [userId]
        );
        return rows;
      }
      throw err;
    }
  },

  async markAllRead(userId) {
    await db.query(
      'UPDATE notifications SET is_read = 1 WHERE user_id = ? AND is_read = 0',
      [userId]
    );
  },
};

module.exports = Notification;
