/**
 * Matchmaking: formatos de jogo, jogadores disponíveis por perto (com "fit" de
 * nível/jogo) e pesquisa de jogadores por nome ou @.
 */
const Matchmaking = require('../models/Matchmaking');
const PlayerLocation = require('../models/PlayerLocation');
const { haversineMeters, roundedDistance } = require('../utils/geo');

const MIN_RADIUS_KM = 1;
const MAX_RADIUS_KM = 50;
const DEFAULT_RADIUS_KM = 5;

// Converte um valor para inteiro positivo, ou null
function toPositiveInt(raw) {
  const n = Number(raw);
  return Number.isInteger(n) && n > 0 ? n : null;
}

// Estilo de jogo a partir do nível de experiência ('COMPETITIVE' => competitive)
function playStyleFromExperience(code) {
  return /COMP/i.test(String(code || '')) ? 'competitive' : 'casual';
}

// Resposta clara quando a migração do matchmaking ainda não foi aplicada
function handleDbError(res, error, context) {
  if (error && error.code === 'ER_NO_SUCH_TABLE') {
    console.error(`${context}: missing table (${error.sqlMessage}).`);
    return res.status(503).json({
      message:
        'Matchmaking unavailable: the tables have not been created (Base_Dados/create.sql and seed.sql).',
    });
  }
  console.error(`${context}:`, error);
  return res.status(500).json({ message: 'Internal matchmaking error.' });
}

// Dados públicos de um jogador para o app
function toPublicPlayer(row, gamesByUser) {
  return {
    id: row.id,
    name: row.name,
    username: row.username ?? null,
    avatar_url: row.avatar_url ?? null,
    presence_status_id: Number(row.presence_status_id),
    presence_status_code: row.presence_status_code,
    presence_status_name: row.presence_status_name,
    play_style: playStyleFromExperience(row.experience_code),
    experience_name: row.experience_name,
    games: gamesByUser.get(row.id) ?? [],
    is_connection: Boolean(row.is_connection),
    in_match: Boolean(row.in_match),
    abandoned_count: Number(row.abandoned_count || 0),
  };
}

/**
 * Pontuação de compatibilidade (0–99) usada para ordenar a lista e no
 * destaque "Strong match". Regras simples e fáceis de ajustar:
 *  - distância: até 40 pontos (mais perto = mais pontos);
 *  - estilo de jogo igual ao meu: 25 (5 se for diferente);
 *  - jogos em comum comigo: até 15;
 *  - "Available to Play": 10 (Online: 5);
 *  - já é minha conexão: 9.
 */
function computeFit({ distanceM, radiusM, candidate, me }) {
  let score = 40 * Math.max(0, 1 - distanceM / radiusM);
  score += candidate.play_style === playStyleFromExperience(me.experience_code) ? 25 : 5;

  const shared = candidate.games.filter((g) => me.game_ids.includes(g.id)).length;
  score += Math.min(15, shared * 8);

  score += candidate.presence_status_id === 2 ? 10 : 5;
  if (candidate.is_connection) score += 9;

  return Math.max(1, Math.min(99, Math.round(score)));
}

/**
 * GET /api/matchmaking/formats
 * Lista os formatos de cada jogo e o nº de jogadores permitido.
 */
exports.getFormats = async (req, res) => {
  try {
    const formats = await Matchmaking.findFormats();
    return res.status(200).json({ success: true, formats });
  } catch (error) {
    return handleDbError(res, error, 'Error listing formats');
  }
};

/**
 * GET /api/matchmaking/candidates
 * Query: game_id, format_id, radius_km (1–50), play_style (casual|competitive|any)
 *
 * Jogadores Online/Available to Play perto de mim, de acordo com os filtros.
 * Exige que eu também esteja a partilhar a localização (mesma regra do mapa)
 * e nunca devolve coordenadas, só a distância arredondada a 500 m.
 */
exports.getCandidates = async (req, res) => {
  try {
    const userId = Number(req.user.id);

    const me = await PlayerLocation.findByUserId(userId);
    if (!me) {
      return res.status(403).json({
        code: 'LOCATION_REQUIRED',
        message: 'Turn on your availability (Available to play) to see nearby players.',
      });
    }

    let gameId = toPositiveInt(req.query.game_id);
    const formatId = toPositiveInt(req.query.format_id);
    if (formatId) {
      const format = await Matchmaking.findFormatById(formatId);
      if (!format) {
        return res.status(400).json({ message: 'Invalid format.' });
      }
      if (gameId && gameId !== format.game_id) {
        return res.status(400).json({ message: 'That format does not belong to this game.' });
      }
      gameId = format.game_id;
    }

    const parsedRadius = Number(req.query.radius_km);
    const radiusKm = Number.isFinite(parsedRadius)
      ? Math.min(Math.max(parsedRadius, MIN_RADIUS_KM), MAX_RADIUS_KM)
      : DEFAULT_RADIUS_KM;
    const radiusM = radiusKm * 1000;

    const styleParam = String(req.query.play_style || 'any').toLowerCase();
    const playStyle = ['casual', 'competitive'].includes(styleParam) ? styleParam : 'any';

    // 1) Quem está a partilhar localização dentro do raio (últimos 10 min)
    const nearby = await PlayerLocation.findNearby({
      lat: me.lat,
      lon: me.lon,
      radius: radiusM,
      excludeUserId: userId,
      maxAgeMinutes: 10,
      limit: 200,
    });

    const distanceByUser = new Map();
    for (const p of nearby) {
      const d = haversineMeters(me.lat, me.lon, p.lat, p.lon);
      if (d <= radiusM) distanceByUser.set(p.user_id, d);
    }

    // 2) Desses, quem está disponível, joga o jogo pedido e não está numa partida
    const rows = await Matchmaking.findAvailablePlayers({
      userIds: [...distanceByUser.keys()],
      currentUserId: userId,
      gameId,
    });

    const [myProfile, gamesByUser] = await Promise.all([
      Matchmaking.findMyMatchProfile(userId),
      Matchmaking.findGamesByUserIds(rows.map((r) => r.id)),
    ]);

    const candidates = rows
      .map((row) => toPublicPlayer(row, gamesByUser))
      .filter((c) => playStyle === 'any' || c.play_style === playStyle)
      .map((c) => {
        const distanceM = distanceByUser.get(c.id);
        return {
          ...c,
          distance_m: roundedDistance(distanceM),
          fit: computeFit({ distanceM, radiusM, candidate: c, me: myProfile }),
        };
      })
      .sort((a, b) => b.fit - a.fit || a.distance_m - b.distance_m);

    return res.status(200).json({
      success: true,
      count: candidates.length,
      filters: { game_id: gameId, format_id: formatId, radius_km: radiusKm, play_style: playStyle },
      candidates,
    });
  } catch (error) {
    return handleDbError(res, error, 'Error listing matchmaking candidates');
  }
};

/**
 * GET /api/matchmaking/players/search?q=texto
 * Procura jogadores por nome ou @username, para criar uma partida com
 * alguém que conheceste pessoalmente. Mínimo 2 carateres, máximo 20 resultados.
 * Só devolve dados públicos (sem distância nem localização).
 */
exports.searchPlayers = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const query = String(req.query.q ?? '').trim().replace(/^@+/, '');

    if (query.length < 2) {
      return res.status(400).json({ message: 'Type at least 2 characters.' });
    }
    if (query.length > 50) {
      return res.status(400).json({ message: 'Search is too long.' });
    }

    const rows = await Matchmaking.searchPlayers({ query, currentUserId: userId, limit: 20 });
    const gamesByUser = await Matchmaking.findGamesByUserIds(rows.map((r) => r.id));
    const players = rows.map((row) => toPublicPlayer(row, gamesByUser));

    return res.status(200).json({ success: true, count: players.length, players });
  } catch (error) {
    return handleDbError(res, error, 'Error searching players');
  }
};
