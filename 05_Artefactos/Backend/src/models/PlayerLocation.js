/**
 * Acesso à BD das localizações aproximadas dos jogadores (player_locations).
 */
const db = require('../config/data_base');

const PlayerLocation = {
  async upsert({
    user_id,
    lat,
    lon,
    game = null,
    presence_mode = 'online',
    is_ready = 0,
  }) {
    await db.query(
      `INSERT INTO player_locations (user_id, lat, lon, game, presence_mode, is_ready)
       VALUES (?, ?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE
         lat = VALUES(lat),
         lon = VALUES(lon),
         game = VALUES(game),
         presence_mode = VALUES(presence_mode),
         is_ready = VALUES(is_ready),
         updated_at = CURRENT_TIMESTAMP`,
      [user_id, lat, lon, game ?? null, presence_mode, is_ready ? 1 : 0]
    );
  },

  async remove(user_id) {
    await db.query(
      'DELETE FROM player_locations WHERE user_id = ?',
      [user_id]
    );
  },

  async findByUserId(user_id) {
    const [rows] = await db.query(
      `SELECT user_id, lat, lon, game, presence_mode, is_ready, updated_at
       FROM player_locations
       WHERE user_id = ?
         AND updated_at > (NOW() - INTERVAL 10 MINUTE)`,
      [user_id]
    );
    return rows[0] || null;
  },

  async findNearby({ lat, lon, radius, excludeUserId, maxAgeMinutes = 10, limit = 50 }) {
    const dLat = radius / 111320;
    const cosLat = Math.cos((lat * Math.PI) / 180);
    const dLon = radius / (111320 * (Math.abs(cosLat) < 1e-6 ? 1e-6 : cosLat));

    const [rows] = await db.query(
      `SELECT pl.user_id, pl.lat, pl.lon, pl.game, pl.presence_mode, pl.is_ready, pl.updated_at,
              u.name, u.avatar_url
       FROM player_locations pl
       JOIN users u ON u.id = pl.user_id
       WHERE pl.user_id <> ?
         AND pl.updated_at > (NOW() - INTERVAL ? MINUTE)
         AND pl.lat BETWEEN ? AND ?
         AND pl.lon BETWEEN ? AND ?
       LIMIT ?`,
      [
        excludeUserId,
        maxAgeMinutes,
        lat - dLat,
        lat + dLat,
        lon - dLon,
        lon + dLon,
        limit,
      ]
    );
    return rows;
  },
};

module.exports = PlayerLocation;
