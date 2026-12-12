const crypto = require('crypto');
const db = require('../config/data_base');
const PlayerLocation = require('../models/PlayerLocation');
const fs = require('fs');
const path = require('path');

// Avisa na consola se a chave secreta para ofuscar coordenadas não estiver definida no .env
if (!process.env.LOCATION_SECRET) {
  console.warn('⚠️  LOCATION_SECRET não definido no .env: a aproximação de localização vai falhar.');
}

// Tamanho da célula da grelha (500 m) e metros aproximados por grau de latitude
const GRID_METERS = 500;
const M_PER_DEG_LAT = 111320;

const PRESENCE_STATUS = Object.freeze({
  OFFLINE: 1,
  ONLINE: 2,
  AVAILABLE_TO_PLAY: 3,
});

function resolvePresenceStatusId(presenceMode) {
  const normalized = (presenceMode || '').toString().trim().toLowerCase();
  if (normalized === 'offline') {
    return PRESENCE_STATUS.OFFLINE;
  }
  if (normalized === 'available_to_play' || normalized === 'availabletoplay') {
    return PRESENCE_STATUS.AVAILABLE_TO_PLAY;
  }
  return PRESENCE_STATUS.ONLINE;
}

async function setPlayerPresence(userId, statusId) {
  await db.query(
    `INSERT INTO player_presence (user_id, status_id, updated_at)
     VALUES (?, ?, NOW())
     ON DUPLICATE KEY UPDATE
       status_id = VALUES(status_id),
       updated_at = NOW()`,
    [userId, statusId]
  );
}

/**
 * Normaliza o estado de presença para os IDs da tabela `presence_statuses`:
 * 1 = ONLINE, 2 = AVAILABLE_TO_PLAY, 3 = OFFLINE.
 */
function resolvePresenceStatusId(raw) {
  if (raw === undefined || raw === null) return null;
  if (typeof raw === 'number' && [1, 2, 3].includes(raw)) return raw;

  const normalized = String(raw).trim().toUpperCase();
  if (normalized === '1' || normalized === 'ONLINE') return 1;
  if (
    normalized === '2' ||
    normalized === 'AVAILABLE_TO_PLAY' ||
    normalized === 'AVAILABLE TO PLAY'
  ) {
    return 2;
  }
  if (normalized === '3' || normalized === 'OFFLINE') return 3;
  return null;
}

/**
 * Aproxima uma coordenada (lat, lon) para o centro de uma célula de ~500 m,
 * aplicando um deslocamento determinístico baseado em HMAC(LOCATION_SECRET, userId).
 * Assim, a localização exata do jogador nunca é guardada nem exposta.
 */
function coarsen(lat, lon, userId) {
  const h = crypto
    .createHmac('sha256', process.env.LOCATION_SECRET)
    .update(String(userId))
    .digest();

  const stepLat = GRID_METERS / M_PER_DEG_LAT;
  const cosLat = Math.cos((lat * Math.PI) / 180);
  // Evita divisão por zero próximo dos polos
  const stepLon = GRID_METERS / (M_PER_DEG_LAT * (Math.abs(cosLat) < 1e-6 ? 1e-6 : cosLat));

  // Calcula deslocamentos dentro da célula a partir dos primeiros bytes do HMAC
  const offLat = (h.readUInt16BE(0) / 65535) * stepLat;
  const offLon = (h.readUInt16BE(2) / 65535) * stepLon;

  // Identifica a célula e devolve o respetivo ponto central deslocado
  const cellLat = Math.floor((lat - offLat) / stepLat);
  const cellLon = Math.floor((lon - offLon) / stepLon);

  return {
    lat: (cellLat + 0.5) * stepLat + offLat,
    lon: (cellLon + 0.5) * stepLon + offLon,
  };
}

/**
 * Calcula a distância em linha reta (em metros) entre dois pontos geográficos
 * usando a fórmula de Haversine.
 */
function haversineMeters(lat1, lon1, lat2, lon2) {
  const R = 6371000; // Raio médio da Terra em metros
  const toRad = (d) => (d * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(a));
}

// ============================================================================
// LOCALIZAÇÃO E PROXIMIDADE
// ============================================================================

/**
- PUT /api/players/me/location
- Atualiza (ou cria) a localização aproximada e o estado de presença do jogador autenticado.
- O userId é sempre obtido do token JWT (req.user.id), nunca confiado no body.
 * PUT /api/players/me/location
 * Atualiza (ou cria) a localização aproximada do jogador autenticado.
 * O userId é sempre obtido do token JWT (req.user.id), nunca confiado no body.
 */
exports.updateMyLocation = async (req, res) => {
  try {
    const userId = req.user.id;
    const lat = parseFloat(req.body.lat);
    const lon = parseFloat(req.body.lon);
    const statusId = resolvePresenceStatusId(req.body.presence_mode);

    // Valida se os valores são numéricos e estão dentro dos limites geográficos
    if (
      Number.isNaN(lat) ||
      Number.isNaN(lon) ||
      Math.abs(lat) > 90 ||
      Math.abs(lon) > 180
    ) {
      return res.status(400).json({ message: 'Coordenadas inválidas.' });
    }

    // Aproxima a coordenada antes de persistir na tabela player_locations
    const coarse = coarsen(lat, lon, userId);
    await PlayerLocation.upsert({
      user_id: userId,
      lat: coarse.lat,
      lon: coarse.lon,
    });

    await setPlayerPresence(userId, statusId);

    return res.status(200).json({
      success: true,
      status_id: statusId,
    });
  } catch (error) {
    console.error('Erro ao atualizar localização:', error.message);
    return res.status(500).json({ message: 'Erro interno.' });
  }
};

/**
- DELETE /api/players/me/location
- Marca o jogador como OFFLINE em player_presence e remove a localização ativa.
 * DELETE /api/players/me/location
 * Remove imediatamente a localização do jogador autenticado quando desativa a partilha.
 */
exports.stopSharing = async (req, res) => {
  try {
    await setPlayerPresence(req.user.id, PRESENCE_STATUS.OFFLINE);
    await PlayerLocation.remove(req.user.id);
    return res.status(200).json({ success: true });
  } catch (error) {
    console.error('Erro ao parar partilha:', error.message);
    return res.status(500).json({ message: 'Erro interno.' });
  }
};

/**
- GET /api/players/nearby
- Lista jogadores disponíveis (ONLINE ou AVAILABLE_TO_PLAY) num raio configurável (500 m a 10 000 m).
- Exige reciprocidade: o próprio utilizador tem de ter localização ativa recente e não estar OFFLINE.
 * GET /api/players/nearby
 * Lista jogadores disponíveis num raio configurável (500 m a 10 000 m).
 * Exige reciprocidade: o próprio utilizador tem de ter localização ativa recente.
 */
exports.getNearbyPlayers = async (req, res) => {
  try {
    const userId = req.user.id;

    // Garante que o utilizador também está a partilhar localização para poder ver outros
    const me = await PlayerLocation.findByUserId(userId);
    if (!me) {
      return res.status(403).json({
        message: 'Ativa a tua disponibilidade para ver jogadores por perto.',
      });
    }

    const [myPresenceRows] = await db.query(
      'SELECT status_id FROM player_presence WHERE user_id = ? LIMIT 1',
      [userId]
    );
    const myStatusId = myPresenceRows[0]?.status_id ?? PRESENCE_STATUS.ONLINE;
    if (myStatusId === PRESENCE_STATUS.OFFLINE) {
      return res.status(403).json({
        message: 'Ativa a tua disponibilidade para ver jogadores por perto.',
      });
    }

    // Normaliza o raio entre 500 m e 10 000 m (padrão: 5 000 m)
    const parsedRadius = parseFloat(req.query.radius);
    const radius = Number.isNaN(parsedRadius)
      ? 5000
      : Math.min(Math.max(parsedRadius, 500), 10000);

    // Busca candidatos ativos nos últimos 10 minutos, excluindo o próprio jogador
    const rows = await PlayerLocation.findNearby({
      lat: me.lat,
      lon: me.lon,
      radius,
      excludeUserId: userId,
      maxAgeMinutes: 10,
      limit: 50,
    });

    const candidateIds = rows.map((p) => Number(p.user_id)).filter((id) => id > 0);
    const presenceByUserId = new Map();

    if (candidateIds.length > 0) {
      const [presenceRows] = await db.query(
        `SELECT pp.user_id, pp.status_id, ps.code AS status_code, ps.name AS status_name
         FROM player_presence pp
         LEFT JOIN presence_statuses ps ON ps.id = pp.status_id
         WHERE pp.user_id IN (?)`,
        [candidateIds]
      );
      for (const pr of presenceRows) {
        presenceByUserId.set(Number(pr.user_id), pr);
      }
    }

    // Filtra pelo raio exato e exclui jogadores com estado OFFLINE
    const players = rows
      .map((p) => {
        const presence = presenceByUserId.get(Number(p.user_id));
        const statusId = presence ? Number(presence.status_id) : PRESENCE_STATUS.ONLINE;
        return {
          id: p.user_id,
          name: p.name,
          avatar: p.avatar,
          lat: p.lat,
          lon: p.lon,
          raw: haversineMeters(me.lat, me.lon, p.lat, p.lon),
          status_id: statusId,
          status_code: presence?.status_code ?? (statusId === PRESENCE_STATUS.AVAILABLE_TO_PLAY ? 'AVAILABLE_TO_PLAY' : 'ONLINE'),
          status_name: presence?.status_name ?? (statusId === PRESENCE_STATUS.AVAILABLE_TO_PLAY ? 'Available to Play' : 'Online'),
          is_ready: statusId === PRESENCE_STATUS.AVAILABLE_TO_PLAY,
        };
      })
      .filter((p) => p.status_id !== PRESENCE_STATUS.OFFLINE && p.raw <= radius)
      .map(({ raw, ...p }) => ({
        ...p,
        distance_m: Math.max(500, Math.round(raw / 500) * 500),
      }));

    return res.status(200).json({
      success: true,
      count: players.length,
      players,
    });
  } catch (error) {
    console.error('Erro ao listar jogadores próximos:', error.message);
    return res.status(500).json({ message: 'Erro interno.' });
  }
};

// ============================================================================
// PERFIL DO JOGADOR
// ============================================================================

/**
 * GET /api/players/me/profile
 * Retorna os dados completos do perfil do jogador autenticado, combinando
 * `users`, `player_profiles`, `experience_levels`, `presence_statuses`
 * e os jogos favoritos em `player_games`.
 */
exports.getMyProfile = async (req, res) => {
  try {
    const userId = req.user.id;

    // Consulta dados base do utilizador e extensão de perfil de jogador
    const [users] = await db.query(
      `SELECT
          u.id,
          u.name,
          u.username,
          u.email,
          u.avatar_url,
          u.account_type_id,
          u.is_visible,
          u.visibility_radius_km,
          pp.bio,
          pp.experience_level_id,
          el.code AS experience_code,
          el.name AS experience_name,
          pp.presence_status_id,
          ps.code AS presence_status_code,
          ps.name AS presence_status_name
       FROM users u
       LEFT JOIN player_profiles pp ON pp.user_id = u.id
       LEFT JOIN experience_levels el ON el.id = pp.experience_level_id
       LEFT JOIN presence_statuses ps ON ps.id = pp.presence_status_id
       WHERE u.id = ?`,
      [userId]
    );

    if (!users.length) {
      return res.status(404).json({ message: 'Utilizador não encontrado.' });
    }

    // Consulta os jogos de TCG associados ao jogador na tabela N:M `player_games`
    const [games] = await db.query(
      `SELECT g.id, g.name, g.description
       FROM player_games pg
       INNER JOIN tcg_games g ON g.id = pg.game_id
       WHERE pg.user_id = ?
       ORDER BY g.name ASC`,
      [userId]
    );

    const row = users[0];

    return res.status(200).json({
      success: true,
      profile: {
        id: row.id,
        name: row.name,
        username: row.username ?? null,
        email: row.email,
        avatar_url: row.avatar_url,
        account_type_id: row.account_type_id,
        is_visible: Boolean(row.is_visible),
        visibility_radius_km: Number(row.visibility_radius_km ?? 5.0),
        bio: row.bio ?? '',
        experience_level_id: row.experience_level_id ?? 2,
        experience_code: row.experience_code ?? 'CASUAL',
        experience_name: row.experience_name ?? 'Casual',
        presence_status_id: row.presence_status_id ?? 2,
        presence_status_code: row.presence_status_code ?? 'AVAILABLE_TO_PLAY',
        presence_status_name: row.presence_status_name ?? 'Available to Play',
        favorite_games: games,
      },
    });
  } catch (error) {
    console.error('Erro ao buscar perfil do jogador:', error);
    return res.status(500).json({ message: 'Erro interno ao buscar perfil.' });
  }
};

/**
 * PUT /api/players/me/profile
 * Atualiza de forma transacional os dados do jogador autenticado em `users`,
 * `player_profiles` e `player_games`, devolvendo o perfil atualizado ao final.
 */
exports.updateMyProfile = async (req, res) => {
  const conn = await db.getConnection();
  try {
    const userId = req.user.id;
    const {
      name,
      username,
      avatar_url,
      bio,
      experience_level_id,
      presence_status_id,
      presence_status,
      is_visible,
      visibility_radius_km,
      favorite_game_ids,
    } = req.body;

    // Inicia transação para garantir consistência entre tabelas
    await conn.beginTransaction();

    // Monta dinamicamente apenas os campos enviados de `users`
    const userUpdates = [];
    const userParams = [];

    if (typeof name === 'string' && name.trim().length > 0) {
      userUpdates.push('name = ?');
      userParams.push(name.trim());
    }
    if (username !== undefined) {
      const cleanUsername =
        typeof username === 'string' ? username.trim().toLowerCase() : '';
      userUpdates.push('username = ?');
      userParams.push(cleanUsername.length > 0 ? cleanUsername : null);
    }
    if (avatar_url !== undefined) {
      userUpdates.push('avatar_url = ?');
      userParams.push(avatar_url || null);
    }
    if (is_visible !== undefined) {
      userUpdates.push('is_visible = ?');
      userParams.push(is_visible ? 1 : 0);
    }
    if (visibility_radius_km !== undefined && !Number.isNaN(Number(visibility_radius_km))) {
      userUpdates.push('visibility_radius_km = ?');
      userParams.push(Number(visibility_radius_km));
    }

    if (userUpdates.length > 0) {
      userParams.push(userId);
      await conn.query(
        `UPDATE users SET ${userUpdates.join(', ')} WHERE id = ?`,
        userParams
      );
    }

    // Busca registo atual de `player_profiles` para preservar campos não enviados
    const [existingProfiles] = await conn.query(
      `SELECT experience_level_id, presence_status_id, bio
       FROM player_profiles
       WHERE user_id = ?`,
      [userId]
    );
    const currentProfile = existingProfiles[0] || null;

    const expId = experience_level_id
      ? Number(experience_level_id)
      : (currentProfile?.experience_level_id ?? 2);

    const statusId =
      resolvePresenceStatusId(presence_status_id) ??
      resolvePresenceStatusId(presence_status) ??
      currentProfile?.presence_status_id ??
      2;

    const nextBio = bio !== undefined ? bio : (currentProfile?.bio ?? '');

    // Cria o perfil caso ainda não exista ou atualiza bio, experiência e status de presença
    await conn.query(
      `INSERT INTO player_profiles (user_id, experience_level_id, presence_status_id, bio)
       VALUES (?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE
         experience_level_id = VALUES(experience_level_id),
         presence_status_id = VALUES(presence_status_id),
         bio = VALUES(bio)`,
      [userId, expId, statusId, nextBio]
    );

    // Sincroniza os jogos favoritos se `favorite_game_ids` for um array
    if (Array.isArray(favorite_game_ids)) {
      await conn.query('DELETE FROM player_games WHERE user_id = ?', [userId]);

      // Remove duplicados e garante inteiros positivos válidos
      const validGameIds = [...new Set(
        favorite_game_ids
          .map((id) => Number(id))
          .filter((id) => Number.isInteger(id) && id > 0)
      )];

      for (const gameId of validGameIds) {
        await conn.query(
          'INSERT IGNORE INTO player_games (user_id, game_id) VALUES (?, ?)',
          [userId, gameId]
        );
      }
    }

    // Confirma todas as alterações na base de dados
    await conn.commit();

    // Reutiliza `getMyProfile` para devolver o estado mais recente do perfil
    return exports.getMyProfile(req, res);
  } catch (error) {
    // Reverte qualquer alteração parcial em caso de erro
    await conn.rollback();

    if (error.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({
        message: 'Esse nome de utilizador (username) já está em uso.',
      });
    }

    console.error('Erro ao atualizar perfil do jogador:', error);
    return res.status(500).json({ message: 'Erro interno ao atualizar perfil.' });
  } finally {
    // Devolve sempre a conexão ao pool
    conn.release();
  }
};

// POST /api/users/me/avatar
exports.uploadMyAvatar = async (req, res) => {
  try {
    const userId = req.user.id;

    if (!req.file) {
      return res.status(400).json({ message: 'Nenhuma imagem enviada.' });
    }

    const [rows] = await db.query(
      'SELECT avatar_url FROM users WHERE id = ?',
      [userId]
    );
    const oldAvatarUrl = rows[0]?.avatar_url;

    const relativeUrl = `/uploads/avatars/${req.file.filename}`;

    await db.query('UPDATE users SET avatar_url = ? WHERE id = ?', [
      relativeUrl,
      userId,
    ]);

    if (
      typeof oldAvatarUrl === 'string' &&
      oldAvatarUrl.startsWith('/uploads/avatars/')
    ) {
      const oldDiskPath = path.join(__dirname, '../..', oldAvatarUrl);
      fs.promises.unlink(oldDiskPath).catch(() => {});
    }

    const fullUrl = `${req.protocol}://${req.get('host')}${relativeUrl}`;

    return res.status(200).json({
      success: true,
      message: 'Foto de perfil atualizada com sucesso.',
      avatar_url: relativeUrl,
      full_avatar_url: fullUrl,
    });
  } catch (error) {
    console.error('Erro ao atualizar avatar:', error);
    return res.status(500).json({
      message: 'Erro interno ao guardar a foto de perfil.',
    });
  }
};