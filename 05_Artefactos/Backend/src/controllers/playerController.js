/**
 * Jogadores: localização aproximada e presença, jogadores por perto e perfil
 * (ler/editar). As localizações são "arredondadas" a células de ~500 m com um
 * segredo (LOCATION_SECRET), para nunca guardar a posição exata.
 */
const crypto = require('crypto');
const db = require('../config/data_base');
const PlayerLocation = require('../models/PlayerLocation');
const PlayerStats = require('../models/PlayerStats');
const { haversineMeters, roundedDistance } = require('../utils/geo');

const LOCATION_SECRET = process.env.LOCATION_SECRET || process.env.JWT_SECRET;
if (!process.env.LOCATION_SECRET) {
  console.warn(
    'LOCATION_SECRET is not set in .env: falling back to JWT_SECRET to obfuscate coordinates.'
  );
}

const GRID_METERS = 500;
const M_PER_DEG_LAT = 111320;

// IDs alinhados com `presence_statuses` em seed.sql:
// 1 = ONLINE, 2 = AVAILABLE_TO_PLAY, 3 = OFFLINE
const PRESENCE_STATUS = Object.freeze({
  ONLINE: 1,
  AVAILABLE_TO_PLAY: 2,
  OFFLINE: 3,
});

const GAME_ID_BY_SLUG = Object.freeze({
  magic: 1,
  mtg: 1,
  pokemon: 2,
  onepiece: 3,
  one_piece: 3,
  yugioh: 4,
});

function resolvePresenceStatusId(raw, fallback = null) {
  if (raw === undefined || raw === null) return fallback;
  if (typeof raw === 'number' && [1, 2, 3].includes(raw)) return raw;

  const normalized = String(raw).trim().toUpperCase();
  if (normalized === '1' || normalized === 'ONLINE') {
    return PRESENCE_STATUS.ONLINE;
  }
  if (
    normalized === '2' ||
    normalized === 'AVAILABLE_TO_PLAY' ||
    normalized === 'AVAILABLETOPLAY' ||
    normalized === 'AVAILABLE TO PLAY'
  ) {
    return PRESENCE_STATUS.AVAILABLE_TO_PLAY;
  }
  if (normalized === '3' || normalized === 'OFFLINE') {
    return PRESENCE_STATUS.OFFLINE;
  }
  return fallback;
}

/**
 * Normaliza a foto de perfil antes de gravar:
 *  - fotos deste servidor ficam SEMPRE como caminho relativo (`/uploads/avatars/x.jpg`),
 *    para não dependerem do IP do computador no momento do envio;
 *  - links externos https/http são mantidos;
 *  - vazio => null (remove a foto);
 *  - qualquer outra coisa (ex.: caminho de ficheiro do telemóvel) => undefined (ignora).
 */
function normalizeAvatarUrl(raw) {
  if (raw === null) return null;
  const value = String(raw).trim();
  if (!value) return null;
  const uploadsIndex = value.indexOf('/uploads/avatars/');
  if (uploadsIndex >= 0) return value.slice(uploadsIndex);
  if (/^https?:\/\//i.test(value)) return value;
  return undefined;
}

function presenceModeForStatus(statusId) {
  if (statusId === PRESENCE_STATUS.AVAILABLE_TO_PLAY) return 'available_to_play';
  if (statusId === PRESENCE_STATUS.OFFLINE) return 'offline';
  return 'online';
}

const PLAYER_ACCOUNT_TYPE_ID = 1;

// Especialização users -> players: estas rotas só fazem sentido para jogadores
// (uma loja não tem linha em `players`, e a BD não deixa criá-la).
async function isPlayerAccount(userId) {
  const [rows] = await db.query('SELECT account_type_id FROM users WHERE id = ? LIMIT 1', [userId]);
  return Number(rows[0]?.account_type_id) === PLAYER_ACCOUNT_TYPE_ID;
}

function rejectNonPlayer(res) {
  return res.status(403).json({ message: 'This feature is only available for player accounts.' });
}

async function setPlayerPresence(userId, statusId) {
  await db.query(
    `INSERT INTO players (user_id, experience_level_id, presence_status_id, bio)
     VALUES (?, 2, ?, '')
     ON DUPLICATE KEY UPDATE
       presence_status_id = VALUES(presence_status_id)`,
    [userId, statusId]
  );
}

function coarsen(lat, lon, userId) {
  const secret = process.env.LOCATION_SECRET || process.env.JWT_SECRET || LOCATION_SECRET;
  if (!secret) {
    throw new Error('LOCATION_SECRET (or JWT_SECRET) is not set in .env.');
  }

  const h = crypto
    .createHmac('sha256', secret)
    .update(String(userId))
    .digest();

  const stepLat = GRID_METERS / M_PER_DEG_LAT;
  const cosLat = Math.cos((lat * Math.PI) / 180);
  const stepLon =
    GRID_METERS / (M_PER_DEG_LAT * (Math.abs(cosLat) < 1e-6 ? 1e-6 : cosLat));

  const offLat = (h.readUInt16BE(0) / 65535) * stepLat;
  const offLon = (h.readUInt16BE(2) / 65535) * stepLon;

  const cellLat = Math.floor((lat - offLat) / stepLat);
  const cellLon = Math.floor((lon - offLon) / stepLon);

  return {
    lat: (cellLat + 0.5) * stepLat + offLat,
    lon: (cellLon + 0.5) * stepLon + offLon,
  };
}

// ============================================================================
// LOCALIZAÇÃO E PROXIMIDADE
// ============================================================================

exports.updateMyLocation = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    if (!(await isPlayerAccount(userId))) return rejectNonPlayer(res);
    const lat = parseFloat(req.body.lat);
    const lon = parseFloat(req.body.lon);
    const statusId = resolvePresenceStatusId(
      req.body.presence_mode,
      PRESENCE_STATUS.ONLINE
    );
    const game =
      typeof req.body.game === 'string' && req.body.game.trim().length > 0
        ? req.body.game.trim().toLowerCase().slice(0, 30)
        : null;

    if (
      Number.isNaN(lat) ||
      Number.isNaN(lon) ||
      Math.abs(lat) > 90 ||
      Math.abs(lon) > 180
    ) {
      return res.status(400).json({ message: 'Invalid coordinates.' });
    }

    const coarse = coarsen(lat, lon, userId);
    await PlayerLocation.upsert({
      user_id: userId,
      lat: coarse.lat,
      lon: coarse.lon,
      game,
      presence_mode: presenceModeForStatus(statusId),
      is_ready: statusId === PRESENCE_STATUS.AVAILABLE_TO_PLAY,
    });

    await setPlayerPresence(userId, statusId);

    return res.status(200).json({
      success: true,
      status_id: statusId,
    });
  } catch (error) {
    console.error('Error updating location:', error.message);
    return res.status(500).json({ message: 'Internal error.' });
  }
};

exports.stopSharing = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    if (!(await isPlayerAccount(userId))) return rejectNonPlayer(res);
    await setPlayerPresence(userId, PRESENCE_STATUS.OFFLINE);
    await PlayerLocation.remove(userId);
    return res.status(200).json({ success: true });
  } catch (error) {
    console.error('Error stopping location sharing:', error.message);
    return res.status(500).json({ message: 'Internal error.' });
  }
};

exports.getNearbyPlayers = async (req, res) => {
  try {
    const userId = Number(req.user.id);

    const me = await PlayerLocation.findByUserId(userId);
    if (!me) {
      return res.status(403).json({
        message: 'Turn on your availability to see nearby players.',
      });
    }

    const [myProfileRows] = await db.query(
      'SELECT presence_status_id FROM players WHERE user_id = ? LIMIT 1',
      [userId]
    );
    const myStatusId =
      Number(myProfileRows[0]?.presence_status_id) || PRESENCE_STATUS.ONLINE;

    if (myStatusId === PRESENCE_STATUS.OFFLINE) {
      return res.status(403).json({
        message: 'Turn on your availability to see nearby players.',
      });
    }

    const parsedRadius = parseFloat(req.query.radius);
    const radius = Number.isNaN(parsedRadius)
      ? 5000
      : Math.min(Math.max(parsedRadius, 500), 10000);

    const rawGame = String(req.query.game || '').trim().toLowerCase();
    const filterGameId = GAME_ID_BY_SLUG[rawGame] || null;

    const rows = await PlayerLocation.findNearby({
      lat: me.lat,
      lon: me.lon,
      radius,
      excludeUserId: userId,
      maxAgeMinutes: 10,
      limit: 50,
    });

    const candidateIds = rows
      .map((p) => Number(p.user_id))
      .filter((id) => id > 0);

    const presenceByUserId = new Map();
    const gamesByUserId = new Map();

    if (candidateIds.length > 0) {
      const [profileRows] = await db.query(
        `SELECT pp.user_id, pp.presence_status_id AS status_id,
                ps.code AS status_code, ps.name AS status_name
         FROM players pp
         LEFT JOIN presence_statuses ps ON ps.id = pp.presence_status_id
         WHERE pp.user_id IN (?)`,
        [candidateIds]
      );
      for (const pr of profileRows) {
        presenceByUserId.set(Number(pr.user_id), pr);
      }

      const [gameRows] = await db.query(
        `SELECT pg.user_id, pg.game_id, g.name AS game_name
         FROM player_games pg
         INNER JOIN tcg_games g ON g.id = pg.game_id
         WHERE pg.user_id IN (?)
         ORDER BY pg.game_id ASC`,
        [candidateIds]
      );
      for (const gr of gameRows) {
        const uid = Number(gr.user_id);
        if (!gamesByUserId.has(uid)) gamesByUserId.set(uid, []);
        gamesByUserId.get(uid).push({
          id: Number(gr.game_id),
          name: gr.game_name,
        });
      }
    }

    const players = rows
      .map((p) => {
        const uid = Number(p.user_id);
        const presence = presenceByUserId.get(uid);
        const statusId = presence?.status_id
          ? Number(presence.status_id)
          : resolvePresenceStatusId(p.presence_mode, PRESENCE_STATUS.ONLINE);
        const userGames = gamesByUserId.get(uid) || [];
        const locationGameId =
          GAME_ID_BY_SLUG[String(p.game || '').trim().toLowerCase()] || null;
        const gameIds = new Set(userGames.map((g) => g.id));
        if (locationGameId) gameIds.add(locationGameId);

        return {
          id: uid,
          name: p.name,
          avatar_url: p.avatar_url ?? null,
          avatar: p.avatar_url ?? null,
          lat: p.lat,
          lon: p.lon,
          raw: haversineMeters(me.lat, me.lon, p.lat, p.lon),
          status_id: statusId,
          status_code:
            presence?.status_code ??
            (statusId === PRESENCE_STATUS.AVAILABLE_TO_PLAY
              ? 'AVAILABLE_TO_PLAY'
              : 'ONLINE'),
          status_name:
            presence?.status_name ??
            (statusId === PRESENCE_STATUS.AVAILABLE_TO_PLAY
              ? 'Available to Play'
              : 'Online'),
          is_ready: statusId === PRESENCE_STATUS.AVAILABLE_TO_PLAY,
          game: p.game || userGames[0]?.name || '',
          _gameIds: gameIds,
        };
      })
      .filter((p) => {
        if (p.status_id === PRESENCE_STATUS.OFFLINE) return false;
        if (p.raw > radius) return false;
        if (filterGameId && !p._gameIds.has(filterGameId)) return false;
        return true;
      })
      .map(({ raw, _gameIds, ...p }) => ({
        ...p,
        distance_m: roundedDistance(raw),
      }));

    return res.status(200).json({
      success: true,
      count: players.length,
      players,
    });
  } catch (error) {
    console.error('Error listing nearby players:', error.message);
    return res.status(500).json({ message: 'Internal error.' });
  }
};

// ============================================================================
// PERFIL DO JOGADOR (próprio e de outros jogadores)
// ============================================================================

async function buildProfilePayload(targetUserId, viewerUserId) {
  const [users] = await db.query(
    `SELECT
        u.id,
        u.name,
        u.username,
        u.email,
        u.avatar_url,
        u.account_type_id,
        pp.is_visible,
        pp.visibility_radius_km,
        pp.bio,
        pp.experience_level_id,
        el.code AS experience_code,
        el.name AS experience_name,
        pp.presence_status_id,
        ps.code AS presence_status_code,
        ps.name AS presence_status_name
     FROM users u
     LEFT JOIN players pp ON pp.user_id = u.id
     LEFT JOIN experience_levels el ON el.id = pp.experience_level_id
     LEFT JOIN presence_statuses ps ON ps.id = pp.presence_status_id
     WHERE u.id = ?`,
    [targetUserId]
  );

  if (!users.length) return null;

  const [games, stats, matches, reviewsData, tournaments, allTime, abandonedCount] = await Promise.all([
    db
      .query(
        `SELECT g.id, g.name, g.description
         FROM player_games pg
         INNER JOIN tcg_games g ON g.id = pg.game_id
         WHERE pg.user_id = ?
         ORDER BY g.name ASC`,
        [targetUserId]
      )
      .then(([rows]) => rows),
    PlayerStats.ensureFreshWeeklyStats(targetUserId),
    PlayerStats.getConfirmedMatchHistory(targetUserId, viewerUserId),
    PlayerStats.getReviews(targetUserId),
    PlayerStats.getFinishedTournaments(targetUserId),
    PlayerStats.getAllTimeStats(targetUserId),
    PlayerStats.getAbandonedCount(targetUserId),
  ]);

  const row = users[0];
  const isSelf = Number(targetUserId) === Number(viewerUserId);

  return {
    id: row.id,
    name: row.name,
    username: row.username ?? null,
    email: isSelf ? row.email : null,
    avatar_url: row.avatar_url,
    account_type_id: row.account_type_id,
    is_visible: row.is_visible === null || row.is_visible === undefined ? true : Boolean(row.is_visible),
    visibility_radius_km: Number(row.visibility_radius_km ?? 5.0),
    bio: row.bio ?? '',
    experience_level_id: row.experience_level_id ?? 2,
    experience_code: row.experience_code ?? 'CASUAL',
    experience_name: row.experience_name ?? 'Casual',
    presence_status_id: row.presence_status_id ?? 2,
    presence_status_code: row.presence_status_code ?? 'AVAILABLE_TO_PLAY',
    presence_status_name: row.presence_status_name ?? 'Available to Play',
    favorite_games: games,
    weekly_matches: stats.weekly_matches,
    weekly_wins: stats.weekly_wins,
    weekly_win_rate: stats.weekly_win_rate,
    stats_week_start: stats.week_start,
    // Estatísticas de sempre: geral, por jogo e por formato (empate = 0,5)
    stats: allTime,
    // Nº de partidas abandonadas (desistências), visível para todos
    abandoned_count: abandonedCount,
    matches,
    rating: reviewsData.rating,
    rating_count: reviewsData.rating_count,
    reviews: reviewsData.reviews,
    tournaments,
  };
}

exports.getMyProfile = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const profile = await buildProfilePayload(userId, userId);
    if (!profile) {
      return res.status(404).json({ message: 'User not found.' });
    }
    return res.status(200).json({ success: true, profile });
  } catch (error) {
    console.error('Error fetching player profile:', error);
    return res.status(500).json({ message: 'Internal error fetching profile.' });
  }
};

exports.getPlayerProfile = async (req, res) => {
  try {
    const targetUserId = Number(req.params.userId);
    const viewerUserId = Number(req.user.id);
    if (!Number.isInteger(targetUserId) || targetUserId <= 0) {
      return res.status(400).json({ message: 'Invalid user ID.' });
    }
    const profile = await buildProfilePayload(targetUserId, viewerUserId);
    if (!profile) {
      return res.status(404).json({ message: 'User not found.' });
    }
    return res.status(200).json({ success: true, profile });
  } catch (error) {
    console.error("Error fetching another player's profile:", error);
    return res.status(500).json({ message: 'Internal error fetching profile.' });
  }
};

exports.updateMyProfile = async (req, res) => {
  const conn = await db.getConnection();
  try {
    const userId = req.user.id;
    if (!(await isPlayerAccount(userId))) return rejectNonPlayer(res);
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

    await conn.beginTransaction();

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
      const normalizedAvatar = normalizeAvatarUrl(avatar_url);
      // undefined = valor inválido (ex.: caminho de ficheiro do telemóvel): não mexe na foto
      if (normalizedAvatar !== undefined) {
        userUpdates.push('avatar_url = ?');
        userParams.push(normalizedAvatar);
      }
    }
    if (userUpdates.length > 0) {
      userParams.push(userId);
      await conn.query(
        `UPDATE users SET ${userUpdates.join(', ')} WHERE id = ?`,
        userParams
      );
    }

    const [existingProfiles] = await conn.query(
      `SELECT experience_level_id, presence_status_id, bio,
              is_visible, visibility_radius_km
       FROM players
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

    // Visibilidade no mapa: atributos do jogador (tabela players)
    const nextVisible =
      is_visible !== undefined ? (is_visible ? 1 : 0) : (currentProfile?.is_visible ?? 1);
    const parsedRadius = Number(visibility_radius_km);
    const nextRadius =
      visibility_radius_km !== undefined && !Number.isNaN(parsedRadius)
        ? parsedRadius
        : (currentProfile?.visibility_radius_km ?? 5.0);

    await conn.query(
      `INSERT INTO players
         (user_id, experience_level_id, presence_status_id, bio, is_visible, visibility_radius_km)
       VALUES (?, ?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE
         experience_level_id = VALUES(experience_level_id),
         presence_status_id = VALUES(presence_status_id),
         bio = VALUES(bio),
         is_visible = VALUES(is_visible),
         visibility_radius_km = VALUES(visibility_radius_km)`,
      [userId, expId, statusId, nextBio, nextVisible, nextRadius]
    );

    if (Array.isArray(favorite_game_ids)) {
      await conn.query('DELETE FROM player_games WHERE user_id = ?', [userId]);

      const validGameIds = [
        ...new Set(
          favorite_game_ids
            .map((id) => Number(id))
            .filter((id) => Number.isInteger(id) && id > 0)
        ),
      ];

      for (const gameId of validGameIds) {
        await conn.query(
          'INSERT IGNORE INTO player_games (user_id, game_id) VALUES (?, ?)',
          [userId, gameId]
        );
      }
    }

    await conn.commit();

    return exports.getMyProfile(req, res);
  } catch (error) {
    await conn.rollback();

    if (error.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({
        message: 'That username is already taken.',
      });
    }

    console.error('Error updating player profile:', error);
    return res.status(500).json({ message: 'Internal error updating profile.' });
  } finally {
    conn.release();
  }
};
