const db = require('../config/data_base');

class Community {
  // Lista comunidades (todas ou apenas as que o utilizador participa),
  // incluindo contagem de membros e se o utilizador atual é membro.
  static async findAll({ currentUserId = null, onlyMember = false } = {}) {
    let sql = `
      SELECT
        c.*,
        COUNT(DISTINCT cm_all.user_id) AS member_count,
        CASE
          WHEN cm_me.user_id IS NOT NULL THEN 1
          ELSE 0
        END AS is_member,
        cm_me.role AS member_role
      FROM communities c
      LEFT JOIN community_members cm_all ON cm_all.community_id = c.id
      LEFT JOIN community_members cm_me
        ON cm_me.community_id = c.id AND cm_me.user_id = ?
    `;

    const params = [currentUserId ?? 0];

    if (onlyMember) {
      sql += ` WHERE cm_me.user_id IS NOT NULL `;
    }

    sql += `
      GROUP BY c.id, cm_me.user_id, cm_me.role
      ORDER BY c.created_at DESC, c.id DESC
    `;

    const [rows] = await db.execute(sql, params);
    return rows;
  }

  // Busca uma comunidade específica pelo ID, com contagem de membros e papel/participação.
  static async findById(communityId, currentUserId = null) {
    const sql = `
      SELECT
        c.*,
        COUNT(DISTINCT cm_all.user_id) AS member_count,
        CASE
          WHEN cm_me.user_id IS NOT NULL THEN 1
          ELSE 0
        END AS is_member,
        cm_me.role AS member_role
      FROM communities c
      LEFT JOIN community_members cm_all ON cm_all.community_id = c.id
      LEFT JOIN community_members cm_me
        ON cm_me.community_id = c.id AND cm_me.user_id = ?
      WHERE c.id = ?
      GROUP BY c.id, cm_me.user_id, cm_me.role
      LIMIT 1
    `;
    const [rows] = await db.execute(sql, [currentUserId ?? 0, communityId]);
    return rows[0] || null;
  }

  // Lista os membros da comunidade com os dados básicos do utilizador.
  static async findMembers(communityId) {
    const sql = `
      SELECT
        cm.user_id,
        cm.role,
        cm.joined_at,
        u.name,
        u.username,
        u.email,
        u.account_type_id,
        u.avatar_url
      FROM community_members cm
      JOIN users u ON u.id = cm.user_id
      WHERE cm.community_id = ?
      ORDER BY cm.joined_at ASC
    `;
    const [rows] = await db.execute(sql, [communityId]);
    return rows;
  }

  // Cria a comunidade numa transação, adiciona o criador como OWNER e cria o canal #general.
  static async create({
    owner_id,
    name,
    description = null,
    icon_url = null,
    game_id = null,
    is_private = 0,
  }) {
    const conn = await db.getConnection();
    try {
      await conn.beginTransaction();

      // Insere a comunidade já com suporte a `icon_url` (null quando não informado).
      const [result] = await conn.execute(
        `
        INSERT INTO communities (owner_id, name, description, icon_url, game_id, is_private)
        VALUES (?, ?, ?, ?, ?, ?)
        `,
        [
          owner_id,
          name.trim(),
          description && description.trim().length > 0 ? description.trim() : null,
          icon_url && icon_url.trim().length > 0 ? icon_url.trim() : null,
          game_id ?? null,
          is_private ? 1 : 0,
        ]
      );

      const communityId = result.insertId;

      // Regista o criador como membro com papel OWNER.
      await conn.execute(
        `
        INSERT IGNORE INTO community_members (community_id, user_id, role)
        VALUES (?, ?, 'OWNER')
        `,
        [communityId, owner_id]
      );

      // Cria o canal inicial padrão da comunidade.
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

  // Adiciona um membro à comunidade (ignora duplicados pela constraint única).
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

  // Remove um membro da comunidade.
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

  // Atualiza os dados da comunidade; só mexe em `icon_url` quando o campo é fornecido (`!== undefined`),
  // evitando apagar uma imagem existente durante edições de texto/privacidade.
  static async update(
    communityId,
    { name, description = null, icon_url, game_id = null, is_private = 0 }
  ) {
    const shouldUpdateIcon = icon_url !== undefined;

    const sql = shouldUpdateIcon
      ? `
        UPDATE communities
        SET
          name = ?,
          description = ?,
          icon_url = ?,
          game_id = ?,
          is_private = ?
        WHERE id = ?
        `
      : `
        UPDATE communities
        SET
          name = ?,
          description = ?,
          game_id = ?,
          is_private = ?
        WHERE id = ?
        `;

    const params = shouldUpdateIcon
      ? [
          name.trim(),
          description && description.trim().length > 0 ? description.trim() : null,
          icon_url && icon_url.trim().length > 0 ? icon_url.trim() : null,
          game_id ?? null,
          is_private ? 1 : 0,
          communityId,
        ]
      : [
          name.trim(),
          description && description.trim().length > 0 ? description.trim() : null,
          game_id ?? null,
          is_private ? 1 : 0,
          communityId,
        ];

    const [result] = await db.execute(sql, params);
    return result.affectedRows;
  }

  // Apaga a comunidade pelo ID (cascata remove relações dependentes configuradas no schema).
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