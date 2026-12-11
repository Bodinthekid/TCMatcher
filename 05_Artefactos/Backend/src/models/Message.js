const db = require('../config/data_base');

class Message {
  // Verifica se o utilizador é membro ou dono da comunidade
  static async isCommunityMember(communityId, userId) {
    const [rows] = await db.query(
      `SELECT 1
       FROM communities c
       LEFT JOIN community_members cm
         ON cm.community_id = c.id AND cm.user_id = ?
       WHERE c.id = ? AND (c.owner_id = ? OR cm.user_id IS NOT NULL)
       LIMIT 1`,
      [userId, communityId, userId]
    );
    return rows.length > 0;
  }

  // Regista ou atualiza quando o utilizador leu o canal pela última vez
  static async markChannelAsRead(channelId, userId) {
    await db.query(
      `INSERT INTO community_channel_reads (channel_id, user_id, last_read_at)
       VALUES (?, ?, NOW())
       ON DUPLICATE KEY UPDATE last_read_at = NOW()`,
      [channelId, userId]
    );
  }

  // Lista mensagens de um canal com dados básicos do remetente
  static async findChannelMessages(channelId, limit = 100) {
    const safeLimit = Math.min(Math.max(Number(limit) || 100, 1), 300);
    const [rows] = await db.query(
      `SELECT
          m.id,
          m.channel_id,
          m.sender_id,
          m.content,
          m.sent_at,
          u.name AS sender_name,
          u.username AS sender_username,
          u.avatar_url AS sender_avatar_url,
          u.account_type_id AS sender_account_type_id
       FROM community_channel_messages m
       INNER JOIN users u ON u.id = m.sender_id
       WHERE m.channel_id = ?
       ORDER BY m.sent_at ASC, m.id ASC
       LIMIT ?`,
      [channelId, safeLimit]
    );
    return rows;
  }

  // Cria uma nova mensagem num canal
  static async createChannelMessage({ channel_id, sender_id, content }) {
    const [result] = await db.query(
      `INSERT INTO community_channel_messages (channel_id, sender_id, content)
       VALUES (?, ?, ?)`,
      [channel_id, sender_id, content.trim()]
    );

    const [rows] = await db.query(
      `SELECT
          m.id,
          m.channel_id,
          m.sender_id,
          m.content,
          m.sent_at,
          u.name AS sender_name,
          u.username AS sender_username,
          u.avatar_url AS sender_avatar_url,
          u.account_type_id AS sender_account_type_id
       FROM community_channel_messages m
       INNER JOIN users u ON u.id = m.sender_id
       WHERE m.id = ?`,
      [result.insertId]
    );
    return rows[0] || null;
  }

  // Lista mensagens diretas (DMs) entre dois utilizadores
  static async findDirectMessages(userA, userB, limit = 150) {
    const safeLimit = Math.min(Math.max(Number(limit) || 150, 1), 300);
    const [rows] = await db.query(
      `SELECT
          cm.id,
          cm.sender_id,
          cm.receiver_id,
          cm.content,
          cm.sent_at,
          cm.is_read,
          s.name AS sender_name,
          s.username AS sender_username,
          s.avatar_url AS sender_avatar_url,
          r.name AS receiver_name,
          r.username AS receiver_username,
          r.avatar_url AS receiver_avatar_url
       FROM chat_messages cm
       INNER JOIN users s ON s.id = cm.sender_id
       INNER JOIN users r ON r.id = cm.receiver_id
       WHERE (cm.sender_id = ? AND cm.receiver_id = ?)
          OR (cm.sender_id = ? AND cm.receiver_id = ?)
       ORDER BY cm.sent_at ASC, cm.id ASC
       LIMIT ?`,
      [userA, userB, userB, userA, safeLimit]
    );
    return rows;
  }

  // Marca mensagens recebidas de outro utilizador como lidas
  static async markDirectMessagesAsRead(currentUserId, otherUserId) {
    await db.query(
      `UPDATE chat_messages
       SET is_read = 1
       WHERE receiver_id = ? AND sender_id = ? AND is_read = 0`,
      [currentUserId, otherUserId]
    );
  }

  // Cria uma mensagem direta (DM) na tabela chat_messages
  static async createDirectMessage({ sender_id, receiver_id, content }) {
    const [result] = await db.query(
      `INSERT INTO chat_messages (sender_id, receiver_id, content, is_read)
       VALUES (?, ?, ?, 0)`,
      [sender_id, receiver_id, content.trim()]
    );

    const [rows] = await db.query(
      `SELECT
          cm.id,
          cm.sender_id,
          cm.receiver_id,
          cm.content,
          cm.sent_at,
          cm.is_read,
          s.name AS sender_name,
          s.username AS sender_username,
          s.avatar_url AS sender_avatar_url,
          r.name AS receiver_name,
          r.username AS receiver_username,
          r.avatar_url AS receiver_avatar_url
       FROM chat_messages cm
       INNER JOIN users s ON s.id = cm.sender_id
       INNER JOIN users r ON r.id = cm.receiver_id
       WHERE cm.id = ?`,
      [result.insertId]
    );
    return rows[0] || null;
  }
}

module.exports = Message;