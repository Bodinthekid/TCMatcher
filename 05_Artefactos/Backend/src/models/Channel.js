/**
 * Acesso à BD dos canais das comunidades (community_channels).
 */
const db = require('../config/data_base');

class Channel {
  // Normaliza nome do canal (ex: "  Deck Help  " -> "deck-help")
  static normalizeName(rawName) {
    return String(rawName || '')
      .trim()
      .toLowerCase()
      .replace(/^#+/, '')
      .replace(/\s+/g, '-')
      .replace(/[^a-z0-9_-]/g, '')
      .slice(0, 80);
  }

  // Lista todos os canais de uma comunidade ordenados por categoria e data
  static async findByCommunityId(communityId) {
    const [rows] = await db.query(
      `SELECT
          ch.id,
          ch.community_id,
          ch.name,
          ch.category,
          ch.created_by,
          ch.created_at,
          u.name AS created_by_name,
          COUNT(m.id) AS messages_count
       FROM community_channels ch
       INNER JOIN users u ON u.id = ch.created_by
       LEFT JOIN community_channel_messages m ON m.channel_id = ch.id
       WHERE ch.community_id = ?
       GROUP BY ch.id
       ORDER BY ch.category ASC, ch.created_at ASC`,
      [communityId]
    );
    return rows;
  }

  // Busca um canal específico por ID
  static async findById(channelId) {
    const [rows] = await db.query(
      `SELECT * FROM community_channels WHERE id = ?`,
      [channelId]
    );
    return rows[0] || null;
  }

  // Cria um novo canal numa comunidade
  static async create({ community_id, name, category = 'General', created_by }) {
    const cleanName = this.normalizeName(name);
    const cleanCategory = String(category || 'General').trim().slice(0, 80) || 'General';

    const [result] = await db.query(
      `INSERT INTO community_channels (community_id, name, category, created_by)
       VALUES (?, ?, ?, ?)`,
      [community_id, cleanName, cleanCategory, created_by]
    );

    const [rows] = await db.query(
      `SELECT
          ch.id,
          ch.community_id,
          ch.name,
          ch.category,
          ch.created_by,
          ch.created_at,
          u.name AS created_by_name,
          0 AS messages_count
       FROM community_channels ch
       INNER JOIN users u ON u.id = ch.created_by
       WHERE ch.id = ?`,
      [result.insertId]
    );
    return rows[0] || null;
  }

  // Apaga um canal pelo ID
  static async delete(channelId) {
    const [result] = await db.query(
      `DELETE FROM community_channels WHERE id = ?`,
      [channelId]
    );
    return result.affectedRows > 0;
  }
}

module.exports = Channel;