/**
 * Acesso à BD das comunidades: listar com contagens (membros, online, não lidas),
 * criar (com o dono como membro e o canal #general), membros e edição.
 */
const db = require('../config/data_base');

class Community {
  static async findAll({ currentUserId = null, onlyMember = false } = {}) {
    const uid = currentUserId ?? 0;

    let sql = `
      SELECT
        c.*,
        COUNT(DISTINCT cm_all.user_id) AS member_count,
        COUNT(
          DISTINCT CASE
            WHEN cm_all.user_id IS NOT NULL
             AND COALESCE(pp_all.presence_status_id, 2) IN (1, 2)
            THEN cm_all.user_id
          END
        ) AS online_count,
        CASE WHEN cm_me.user_id IS NOT NULL THEN 1 ELSE 0 END AS is_member,
        cm_me.role AS member_role,
        -- Verificada = criada por uma conta de loja (account_type_id = 2)
        MAX(owner_u.account_type_id = 2) AS is_verified,
        MAX(ccm.sent_at) AS last_message_at,
        COUNT(
          DISTINCT CASE
            WHEN cm_me.user_id IS NOT NULL
             AND ccm.id IS NOT NULL
             AND ccm.sender_id <> ?
             AND (ccr.last_read_at IS NULL OR ccm.sent_at > ccr.last_read_at)
            THEN ccm.id
          END
        ) AS unread_count
      FROM communities c
      LEFT JOIN users owner_u
        ON owner_u.id = c.owner_id
      LEFT JOIN community_members cm_all
        ON cm_all.community_id = c.id
      LEFT JOIN players pp_all
        ON pp_all.user_id = cm_all.user_id
      LEFT JOIN community_members cm_me
        ON cm_me.community_id = c.id AND cm_me.user_id = ?
      LEFT JOIN community_channels cc
        ON cc.community_id = c.id
      LEFT JOIN community_channel_messages ccm
        ON ccm.channel_id = cc.id
      LEFT JOIN community_channel_reads ccr
        ON ccr.channel_id = cc.id AND ccr.user_id = ?
    `;

    const params = [uid, uid, uid];

    if (onlyMember) {
      sql += ` WHERE cm_me.user_id IS NOT NULL `;
    }

    sql += `
      GROUP BY c.id, cm_me.user_id, cm_me.role
      ORDER BY
        (MAX(ccm.sent_at) IS NULL) ASC,
        MAX(ccm.sent_at) DESC,
        c.created_at DESC,
        c.id DESC
    `;

    const [rows] = await db.execute(sql, params);
    return rows;
  }

  static async findById(communityId, currentUserId = null) {
    const sql = `
      SELECT
        c.*,
        COUNT(DISTINCT cm_all.user_id) AS member_count,
        COUNT(
          DISTINCT CASE
            WHEN cm_all.user_id IS NOT NULL
             AND COALESCE(pp_all.presence_status_id, 2) IN (1, 2)
            THEN cm_all.user_id
          END
        ) AS online_count,
        CASE WHEN cm_me.user_id IS NOT NULL THEN 1 ELSE 0 END AS is_member,
        cm_me.role AS member_role,
        MAX(owner_u.account_type_id = 2) AS is_verified
      FROM communities c
      LEFT JOIN users owner_u ON owner_u.id = c.owner_id
      LEFT JOIN community_members cm_all ON cm_all.community_id = c.id
      LEFT JOIN players pp_all ON pp_all.user_id = cm_all.user_id
      LEFT JOIN community_members cm_me ON cm_me.community_id = c.id AND cm_me.user_id = ?
      WHERE c.id = ?
      GROUP BY c.id, cm_me.user_id, cm_me.role
      LIMIT 1
    `;
    const [rows] = await db.execute(sql, [currentUserId ?? 0, communityId]);
    return rows[0] || null;
  }

  static async findMembers(communityId) {
    const sql = `
      SELECT
        cm.user_id,
        cm.role,
        cm.joined_at,
        COALESCE(st.store_name, u.name) AS name,
        u.username,
        u.account_type_id,
        (u.account_type_id = 2) AS is_store,
        u.avatar_url
      FROM community_members cm
      JOIN users u ON u.id = cm.user_id
      LEFT JOIN stores st ON st.user_id = u.id
      WHERE cm.community_id = ?
      ORDER BY (cm.role = 'OWNER') DESC, cm.joined_at ASC
    `;
    const [rows] = await db.execute(sql, [communityId]);
    return rows;
  }

  static async create({
    owner_id,
    name,
    description = null,
    game_id = null,
    is_private = 0,
  }) {
    const conn = await db.getConnection();
    try {
      await conn.beginTransaction();

      const [result] = await conn.execute(
        `
        INSERT INTO communities (owner_id, name, description, game_id, is_private)
        VALUES (?, ?, ?, ?, ?)
        `,
        [
          owner_id,
          name.trim(),
          description && description.trim().length > 0 ? description.trim() : null,
          game_id ?? null,
          is_private ? 1 : 0,
        ]
      );

      const communityId = result.insertId;

      await conn.execute(
        `
        INSERT IGNORE INTO community_members (community_id, user_id, role)
        VALUES (?, ?, 'OWNER')
        `,
        [communityId, owner_id]
      );

      await conn.execute(
        `
        INSERT INTO community_channels (community_id, name, category, created_by)
        VALUES (?, 'general', 'General', ?)
        `,
        [communityId, owner_id]
      );

      await conn.commit();
      return await this.findById(communityId, owner_id);
    } catch (error) {
      await conn.rollback();
      throw error;
    } finally {
      conn.release();
    }
  }

  static async addMember(communityId, userId, role = 'MEMBER') {
    const [result] = await db.execute(
      `
      INSERT IGNORE INTO community_members (community_id, user_id, role)
      VALUES (?, ?, ?)
      `,
      [communityId, userId, role]
    );
    return result.affectedRows;
  }

  static async removeMember(communityId, userId) {
    const [result] = await db.execute(
      `
      DELETE FROM community_members
      WHERE community_id = ? AND user_id = ?
      `,
      [communityId, userId]
    );
    return result.affectedRows;
  }

  static async update(communityId, { name, description = null, game_id = null, is_private = 0 }) {
    const [result] = await db.execute(
      `
      UPDATE communities
      SET name = ?, description = ?, game_id = ?, is_private = ?
      WHERE id = ?
      `,
      [
        name.trim(),
        description && description.trim().length > 0 ? description.trim() : null,
        game_id ?? null,
        is_private ? 1 : 0,
        communityId,
      ]
    );
    return result.affectedRows;
  }

  static async delete(communityId) {
    const [result] = await db.execute(
      `
      DELETE FROM communities
      WHERE id = ?
      `,
      [communityId]
    );
    return result.affectedRows;
  }
}

module.exports = Community;