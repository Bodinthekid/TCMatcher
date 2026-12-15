/**
 * Acesso à BD das mensagens de canal (com leituras para as não lidas) e das
 * mensagens diretas (DM).
 */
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
          COALESCE(st.store_name, u.name) AS sender_name,
          u.username AS sender_username,
          u.avatar_url AS sender_avatar_url,
          u.account_type_id AS sender_account_type_id
       FROM community_channel_messages m
       INNER JOIN users u ON u.id = m.sender_id
       LEFT JOIN stores st ON st.user_id = u.id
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
          COALESCE(st.store_name, u.name) AS sender_name,
          u.username AS sender_username,
          u.avatar_url AS sender_avatar_url,
          u.account_type_id AS sender_account_type_id
       FROM community_channel_messages m
       INNER JOIN users u ON u.id = m.sender_id
       LEFT JOIN stores st ON st.user_id = u.id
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

  // Lista conversas ativas de DM do utilizador atual com preview, unread_count e status do outro utilizador
  static async findDirectThreads(currentUserId) {
    const [rows] = await db.query(
      `SELECT
          u.id AS other_user_id,
          u.name,
          u.username,
          u.avatar_url,
          COALESCE(pp.presence_status_id, 2) AS presence_status_id,
          COALESCE(ps.code, 'AVAILABLE_TO_PLAY') AS presence_status_code,
          COALESCE(ps.name, 'Available to Play') AS presence_status_name,
          last_msg.content AS last_message,
          last_msg.sent_at AS last_message_at,
          last_msg.sender_id AS last_sender_id,
          COALESCE(unread_agg.unread_count, 0) AS unread_count
       FROM (
         SELECT
           CASE
             WHEN sender_id = ? THEN receiver_id
             ELSE sender_id
           END AS other_id,
           MAX(id) AS max_msg_id
         FROM chat_messages
         WHERE sender_id = ? OR receiver_id = ?
         GROUP BY other_id
       ) latest
       INNER JOIN users u ON u.id = latest.other_id
       LEFT JOIN players pp ON pp.user_id = u.id
       LEFT JOIN presence_statuses ps ON ps.id = pp.presence_status_id
       INNER JOIN chat_messages last_msg ON last_msg.id = latest.max_msg_id
       LEFT JOIN (
         SELECT
           sender_id AS other_id,
           COUNT(*) AS unread_count
         FROM chat_messages
         WHERE receiver_id = ? AND is_read = 0
         GROUP BY sender_id
       ) unread_agg ON unread_agg.other_id = latest.other_id
       ORDER BY last_msg.sent_at DESC, last_msg.id DESC`,
      [currentUserId, currentUserId, currentUserId, currentUserId]
    );
    return rows;
  }

  // Lista utilizadores conectados (ACCEPTED) com status atual para iniciar novos chats de DM
  static async findConnectedPlayersForDm(currentUserId) {
    const [rows] = await db.query(
      `SELECT
          u.id,
          u.name,
          u.username,
          u.avatar_url,
          COALESCE(pp.presence_status_id, 2) AS presence_status_id,
          COALESCE(ps.code, 'AVAILABLE_TO_PLAY') AS presence_status_code,
          COALESCE(ps.name, 'Available to Play') AS presence_status_name
       FROM user_connections uc
       INNER JOIN users u
         ON u.id = CASE
           WHEN uc.requester_id = ? THEN uc.addressee_id
           ELSE uc.requester_id
         END
       LEFT JOIN players pp ON pp.user_id = u.id
       LEFT JOIN presence_statuses ps ON ps.id = pp.presence_status_id
       WHERE (uc.requester_id = ? OR uc.addressee_id = ?)
         AND uc.status_id = 2
       ORDER BY u.name ASC`,
      [currentUserId, currentUserId, currentUserId]
    );
    return rows;
  }
}

module.exports = Message;