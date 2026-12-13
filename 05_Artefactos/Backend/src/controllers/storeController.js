const axios = require('axios');
const fs = require('fs');
const path = require('path');
const db = require('../config/data_base');
const Store = require('../models/Store');
const Notification = require('../models/Notification');
const { haversineMeters, roundedDistance } = require('../utils/geo');

// ===========================================================================
// Utilitários
// ===========================================================================

const PLAYER_ACCOUNT_TYPE_ID = 1;
const ADMIN_ACCOUNT_TYPE_ID = 3;
const NEARBY_STORES_RADIUS_M = 15000;

class HttpError extends Error {
  constructor(status, message, code) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

function sendError(res, error, context) {
  if (error instanceof HttpError) {
    return res.status(error.status).json({
      success: false,
      message: error.message,
      ...(error.code ? { code: error.code } : {}),
    });
  }
  console.error(`${context}:`, error);
  return res.status(500).json({ success: false, message: 'Erro interno nas lojas.' });
}

function toPositiveInt(raw) {
  const n = Number(raw);
  return Number.isInteger(n) && n > 0 ? n : null;
}

async function accountTypeOf(userId) {
  const [rows] = await db.query('SELECT account_type_id FROM users WHERE id = ? LIMIT 1', [userId]);
  return Number(rows[0]?.account_type_id) || null;
}

async function requireStoreAccount(req) {
  const userId = Number(req.user.id);
  if ((await accountTypeOf(userId)) !== Store.STORE_ACCOUNT_TYPE_ID) {
    throw new HttpError(403, 'Esta funcionalidade é só para contas de loja.');
  }
  return userId;
}

async function requireAdmin(req) {
  if ((await accountTypeOf(Number(req.user.id))) !== ADMIN_ACCOUNT_TYPE_ID) {
    throw new HttpError(403, 'Apenas administradores.');
  }
}

/** Avatar/banner guardado: caminho relativo de /uploads ou URL https. */
function normalizeImageUrl(raw, folder) {
  if (raw === undefined) return undefined;
  if (raw === null) return null;
  const value = String(raw).trim();
  if (!value || value === 'null') return null;
  const marker = `/uploads/${folder}/`;
  const idx = value.indexOf(marker);
  if (idx >= 0) return value.slice(idx);
  if (/^https:\/\//i.test(value) && value.length <= 255) return value;
  return undefined; // caminhos locais do telemóvel, etc.: ignorar
}

function text(raw, { field, max, min = 0, required = false }) {
  if (raw === undefined) return undefined;
  const value = raw === null ? '' : String(raw).trim();
  if (required && value.length < Math.max(1, min)) {
    throw new HttpError(400, `${field} tem de ter pelo menos ${Math.max(1, min)} carateres.`);
  }
  if (value.length > max) throw new HttpError(400, `${field} pode ter no máximo ${max} carateres.`);
  return value.length ? value : null;
}

function parseLatLon(lat, lon) {
  if (lat === undefined && lon === undefined) return null;
  const la = Number(lat);
  const lo = Number(lon);
  if (!Number.isFinite(la) || !Number.isFinite(lo) || Math.abs(la) > 90 || Math.abs(lo) > 180) {
    throw new HttpError(400, 'Localização inválida.');
  }
  return { lat: la, lon: lo };
}

// ===========================================================================
// Formato de resposta
// ===========================================================================

function toApiTournament(t) {
  return {
    id: t.id,
    title: t.title,
    game_id: t.game_id,
    game_name: t.game_name,
    start_time: t.start_time,
    max_slots: Number(t.max_slots) || 0,
    registered_count: Number(t.registered_count) || 0,
    entry_fee: Number(t.entry_fee) || 0,
    is_private: Number(t.is_private) === 1,
    is_official: t.type_code === 'OFFICIAL',
    status: t.status || 'OPEN',
  };
}

function toApiStore(store, { includePrivate = false } = {}) {
  const lat = store.latitude == null ? null : Number(store.latitude);
  const lon = store.longitude == null ? null : Number(store.longitude);
  return {
    user_id: Number(store.user_id),
    name: store.store_name || store.owner_name,
    username: store.username || null,
    avatar_url: store.avatar_url || null,
    banner_url: store.banner_url || null,
    bio: store.bio || '',
    address: store.address || '',
    phone: store.phone || '',
    opening_hours: store.opening_hours || '',
    website: store.website || '',
    tables_count: Number(store.tables_count) || 0,
    is_verified: store.status === 'approved',
    // Morada pública de um negócio: pode ser mostrada (ex.: "Get directions")
    latitude: lat,
    longitude: lon,
    has_location: lat != null && lon != null,
    linked_to_map: Boolean(store.google_place_id),
    ...(includePrivate ? { status: store.status || 'pending' } : {}),
  };
}

async function buildProfile(storeUserId, viewerId) {
  const store = await Store.findByUserId(storeUserId);
  if (!store) return null;
  const isOwner = viewerId && Number(viewerId) === Number(storeUserId);

  const [tournaments, reviews, playersHosted] = await Promise.all([
    Store.findTournaments(storeUserId, { includePrivate: isOwner }),
    Store.getReviews(storeUserId),
    Store.countPlayersHosted(storeUserId),
  ]);

  let canRate = false;
  let myRating = null;
  if (viewerId && !isOwner && (await accountTypeOf(viewerId)) === PLAYER_ACCOUNT_TYPE_ID) {
    const [ratable, mine] = await Promise.all([
      Store.findRatableTournament(storeUserId, viewerId),
      Store.findMyRating(storeUserId, viewerId),
    ]);
    canRate = Boolean(ratable);
    myRating = mine ? { stars: Number(mine.stars), comment: mine.comment || '' } : null;
  }

  const apiTournaments = tournaments.map(toApiTournament);
  const now = Date.now();
  return {
    ...toApiStore(store, { includePrivate: isOwner }),
    is_own_store: Boolean(isOwner),
    tournaments: apiTournaments,
    upcoming_count: apiTournaments.filter(
      (t) => t.status !== 'FINISHED' && new Date(t.start_time).getTime() > now
    ).length,
    players_hosted: playersHosted,
    rating: reviews.rating,
    rating_count: reviews.rating_count,
    reviews: reviews.reviews,
    can_rate: canRate,
    my_rating: myRating,
  };
}

// ===========================================================================
// Lista e perfis
// ===========================================================================

/** GET /api/stores — lojas registadas (sem dados privados). */
exports.getAllStores = async (req, res) => {
  try {
    const stores = await Store.findAll();
    return res.status(200).json(stores.map((s) => toApiStore(s)));
  } catch (error) {
    return sendError(res, error, 'Erro ao listar lojas');
  }
};

/** GET /api/stores/user/:userId — dados básicos da loja de um utilizador. */
exports.getStoreByUserId = async (req, res) => {
  try {
    const userId = toPositiveInt(req.params.userId);
    if (!userId) throw new HttpError(400, 'ID de utilizador inválido.');
    const store = await Store.findByUserId(userId);
    if (!store) throw new HttpError(404, 'Loja não encontrada para este utilizador.');
    return res.status(200).json(toApiStore(store));
  } catch (error) {
    return sendError(res, error, 'Erro ao buscar loja');
  }
};

/** GET /api/stores/:userId/profile (sessão opcional) — perfil público completo. */
exports.getStoreProfile = async (req, res) => {
  try {
    const userId = toPositiveInt(req.params.userId);
    if (!userId) throw new HttpError(400, 'ID de loja inválido.');
    const profile = await buildProfile(userId, req.user?.id ? Number(req.user.id) : null);
    if (!profile) throw new HttpError(404, 'Loja não encontrada.');
    return res.status(200).json({ success: true, store: profile });
  } catch (error) {
    return sendError(res, error, 'Erro ao buscar perfil da loja');
  }
};

/** GET /api/stores/me — perfil da loja da sessão (inclui torneios privados e estado). */
exports.getMyStore = async (req, res) => {
  try {
    const userId = await requireStoreAccount(req);
    let profile = await buildProfile(userId, userId);
    if (!profile) {
      // Conta de loja sem linha em `stores` (dados antigos): cria uma vazia
      const [u] = await db.query('SELECT name FROM users WHERE id = ?', [userId]);
      await Store.create({
        user_id: userId,
        store_name: u[0]?.name || 'Loja',
        address: 'Morada por definir',
      });
      profile = await buildProfile(userId, userId);
    }
    return res.status(200).json({ success: true, store: profile });
  } catch (error) {
    return sendError(res, error, 'Erro ao buscar a minha loja');
  }
};

// ===========================================================================
// Editar
// ===========================================================================

/**
 * PUT /api/stores/me
 * Body (tudo opcional exceto nome/morada na 1.ª vez): store_name, username,
 * address, phone, opening_hours, bio, website, tables_count, avatar_url,
 * banner_url, latitude + longitude.
 */
exports.updateMyStore = async (req, res) => {
  try {
    const userId = await requireStoreAccount(req);
    const b = req.body || {};

    const fields = {
      store_name: text(b.store_name ?? b.storeName, { field: 'O nome da loja', min: 2, max: 150, required: true }),
      address: text(b.address, { field: 'A morada', min: 3, max: 255, required: true }),
      phone: text(b.phone, { field: 'O telefone', max: 20 }),
      opening_hours: text(b.opening_hours ?? b.openingHours, { field: 'O horário', max: 100 }),
      bio: text(b.bio, { field: 'A descrição', max: 500 }),
      website: text(b.website, { field: 'O site', max: 255 }),
      // Banner: caminho de /uploads/banners (upload) ou https; '' remove
      banner_url: normalizeImageUrl(b.banner_url, 'banners'),
    };
    if (fields.phone && !/^[+()\d\s-]{6,20}$/.test(fields.phone)) {
      throw new HttpError(400, 'Telefone inválido.');
    }
    if (fields.website && !/^https?:\/\//i.test(fields.website)) {
      fields.website = `https://${fields.website}`;
    }
    if (fields.website && !/^https?:\/\/[^\s/$.?#][^\s]*\.[^\s]{2,}$/i.test(fields.website)) {
      throw new HttpError(400, 'Endereço do site inválido.');
    }
    if (b.tables_count !== undefined && b.tables_count !== null && b.tables_count !== '') {
      const n = Number(b.tables_count);
      if (!Number.isInteger(n) || n < 0 || n > 500) {
        throw new HttpError(400, 'O nº de mesas tem de estar entre 0 e 500.');
      }
      fields.tables_count = n;
    }

    let username;
    if (b.username !== undefined) {
      username = String(b.username || '').trim().replace(/^@/, '').toLowerCase();
      if (!/^[a-z0-9_.]{3,30}$/.test(username)) {
        throw new HttpError(400, 'O @ da loja tem de ter 3–30 carateres (letras, números, _ ou .).');
      }
      if (await Store.isUsernameTaken(username, userId)) {
        throw new HttpError(409, 'Esse @ já está a ser usado.');
      }
    }

    const location = parseLatLon(b.latitude, b.longitude);
    await Store.upsertProfile(userId, fields, {
      avatarUrl: normalizeImageUrl(b.avatar_url, 'avatars'),
      username,
      latitude: location?.lat,
      longitude: location?.lon,
    });

    const profile = await buildProfile(userId, userId);
    return res.status(200).json({
      success: true,
      message: 'Perfil da loja atualizado com sucesso.',
      store: profile,
    });
  } catch (error) {
    if (error.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({ success: false, message: 'Esse @ já está a ser usado.' });
    }
    return sendError(res, error, 'Erro ao atualizar perfil da loja');
  }
};

/** POST /api/stores/me/banner (multipart, campo "banner"). */
exports.uploadMyBanner = async (req, res) => {
  try {
    const userId = await requireStoreAccount(req);
    if (!req.file) throw new HttpError(400, 'Nenhuma imagem enviada.');
    const relativeUrl = `/uploads/banners/${req.file.filename}`;
    const result = await Store.setBanner(userId, relativeUrl);
    if (!result.found) throw new HttpError(404, 'Completa primeiro o perfil da loja.');
    if (typeof result.old === 'string' && result.old.startsWith('/uploads/banners/')) {
      fs.promises.unlink(path.join(__dirname, '../..', result.old)).catch(() => {});
    }
    return res.status(200).json({ success: true, banner_url: relativeUrl });
  } catch (error) {
    if (req.file) fs.promises.unlink(req.file.path).catch(() => {});
    return sendError(res, error, 'Erro ao guardar banner');
  }
};

// ===========================================================================
// Google Maps: reivindicar e aprovar
// ===========================================================================

/**
 * POST /api/stores/me/claim  (também /api/stores/claim)
 * Body: { place_id, name, address, lat, lon } — sítio escolhido no mapa.
 * Fica "pending" até um administrador aprovar.
 */
exports.claimStore = async (req, res) => {
  try {
    const userId = await requireStoreAccount(req);
    const b = req.body || {};
    const placeId = String(b.place_id ?? b.storeMapId ?? '').trim();
    if (!placeId || placeId.length > 255) throw new HttpError(400, 'Escolhe uma loja do mapa.');
    const location = parseLatLon(b.lat, b.lon);

    const outcome = await Store.claimPlace(userId, {
      placeId,
      name: text(b.name ?? b.storeName, { field: 'O nome', max: 150 }) || null,
      address: text(b.address, { field: 'A morada', max: 255 }) || null,
      lat: location?.lat,
      lon: location?.lon,
    });
    if (outcome.status === 'taken') {
      throw new HttpError(409, 'Esta loja do mapa já foi reivindicada por outra conta.');
    }
    return res.status(200).json({
      success: true,
      message: 'Pedido enviado! A loja fica verificada depois de aprovada.',
      store: await buildProfile(userId, userId),
    });
  } catch (error) {
    if (error.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({ success: false, message: 'Esta loja do mapa já foi reivindicada por outra conta.' });
    }
    return sendError(res, error, 'Erro ao reivindicar loja');
  }
};

/** GET /api/stores/pending — lojas à espera de aprovação (admin). */
exports.getPendingStores = async (req, res) => {
  try {
    await requireAdmin(req);
    const stores = await Store.findPending();
    return res.status(200).json({ success: true, stores: stores.map((s) => toApiStore(s, { includePrivate: true })) });
  } catch (error) {
    return sendError(res, error, 'Erro ao listar lojas pendentes');
  }
};

/** POST /api/stores/:userId/approve | /reject (admin). */
exports.setStoreStatus = (status) => async (req, res) => {
  try {
    await requireAdmin(req);
    const userId = toPositiveInt(req.params.userId);
    if (!userId) throw new HttpError(400, 'ID de loja inválido.');
    if (!(await Store.setStatus(userId, status))) throw new HttpError(404, 'Loja não encontrada.');
    await Notification.create({
      userId,
      typeId: Notification.TYPE.GENERAL,
      title: status === 'approved' ? 'Loja verificada ✅' : 'Verificação da loja recusada',
      subtitle:
        status === 'approved'
          ? 'A tua loja já aparece como verificada no mapa dos jogadores.'
          : 'Revê os dados da loja e volta a escolher a loja no mapa.',
      actionType: 'STORE_STATUS',
      referenceId: userId,
    });
    return res.status(200).json({ success: true, status });
  } catch (error) {
    return sendError(res, error, 'Erro ao alterar estado da loja');
  }
};

// ===========================================================================
// Lojas perto (mapa dos jogadores): Google Maps + lojas registadas
// ===========================================================================

const BLOCKED_NAME_PATTERNS = [/\bfnac\b/, /\bcontinente\b/, /\bcex\b/, /books/];
const NEARBY_CACHE_TTL_MS = 5 * 60 * 1000;
const MAX_CACHE_ENTRIES = 200;
const nearbyStoresCache = new Map();

function isBlockedStoreName(name = '') {
  const normalized = String(name).normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();
  return BLOCKED_NAME_PATTERNS.some((regex) => regex.test(normalized));
}

function pruneCache() {
  if (nearbyStoresCache.size <= MAX_CACHE_ENTRIES) return;
  const now = Date.now();
  for (const [key, entry] of nearbyStoresCache.entries()) {
    if (entry.expiresAt <= now) nearbyStoresCache.delete(key);
  }
}

/** Pesquisa lojas TCG no Google Places (com cache de 5 min por zona). */
async function fetchGooglePlaces(lat, lon) {
  const apiKey = process.env.GOOGLE_MAPS_API_KEY;
  if (!apiKey) return [];

  const cacheKey = `${lat.toFixed(2)}:${lon.toFixed(2)}`;
  const cached = nearbyStoresCache.get(cacheKey);
  if (cached && cached.expiresAt > Date.now()) return cached.stores;

  const searchQueries = ['lojas tcg', 'card game store', 'mercadia games', 'versus game center'];
  const url = 'https://places.googleapis.com/v1/places:searchText';
  const headers = {
    'Content-Type': 'application/json',
    'X-Goog-Api-Key': apiKey,
    'X-Goog-FieldMask': 'places.id,places.displayName,places.formattedAddress,places.location,places.rating',
  };

  const results = await Promise.allSettled(
    searchQueries.map((q) =>
      axios.post(
        url,
        {
          textQuery: q,
          locationBias: { circle: { center: { latitude: lat, longitude: lon }, radius: NEARBY_STORES_RADIUS_M } },
        },
        { headers, timeout: 6000 }
      )
    )
  );

  const unique = new Map();
  results.forEach((result, index) => {
    if (result.status === 'rejected') {
      console.error(`Erro na query ${searchQueries[index]} (Places):`, result.reason?.response?.data || result.reason?.message);
      return;
    }
    for (const place of result.value?.data?.places || []) {
      if (!place?.id || isBlockedStoreName(place.displayName?.text)) continue;
      const pLat = place.location?.latitude;
      const pLon = place.location?.longitude;
      if (typeof pLat !== 'number' || typeof pLon !== 'number') continue;
      if (!unique.has(place.id)) {
        unique.set(place.id, {
          id: place.id,
          name: place.displayName?.text || 'Loja TCG',
          lat: pLat,
          lon: pLon,
          address: place.formattedAddress || 'Morada comercial',
          rating: place.rating || 0.0,
          is_verified: false,
          store_user_id: null,
        });
      }
    }
  });

  const stores = Array.from(unique.values());
  pruneCache();
  nearbyStoresCache.set(cacheKey, { stores, expiresAt: Date.now() + NEARBY_CACHE_TTL_MS });
  return stores;
}

/**
 * GET /api/stores/nearby?lat=&lon=
 * Lojas do Google Maps + lojas registadas na app. Uma loja registada liga ao
 * seu perfil (store_user_id); só as aprovadas aparecem como verificadas.
 */
exports.getNearbyStores = async (req, res) => {
  try {
    const lat = parseFloat(req.query.lat);
    const lon = parseFloat(req.query.lon);
    if (Number.isNaN(lat) || Number.isNaN(lon) || Math.abs(lat) > 90 || Math.abs(lon) > 180) {
      throw new HttpError(400, 'Latitude e longitude válidas são obrigatórias.');
    }

    const [googleStores, registered] = await Promise.all([
      fetchGooglePlaces(lat, lon).catch((err) => {
        console.error('Google Places falhou:', err?.message);
        return [];
      }),
      Store.findRegisteredNear(lat, lon, NEARBY_STORES_RADIUS_M),
    ]);

    const byPlace = new Map(
      registered.filter((s) => s.google_place_id).map((s) => [s.google_place_id, s])
    );
    const linkedUserIds = new Set();

    const merged = googleStores.map((g) => {
      const mine = byPlace.get(g.id);
      if (!mine) return { ...g };
      linkedUserIds.add(Number(mine.user_id));
      return {
        ...g,
        name: mine.store_name || g.name,
        is_verified: mine.status === 'approved',
        store_user_id: Number(mine.user_id),
        phone: mine.phone || null,
        opening_hours: mine.opening_hours || null,
      };
    });

    for (const s of registered) {
      if (linkedUserIds.has(Number(s.user_id))) continue;
      if (s.latitude == null || s.longitude == null) continue;
      const sLat = Number(s.latitude);
      const sLon = Number(s.longitude);
      if (haversineMeters(lat, lon, sLat, sLon) > NEARBY_STORES_RADIUS_M) continue;
      merged.push({
        id: `store:${s.user_id}`,
        name: s.store_name,
        lat: sLat,
        lon: sLon,
        address: s.address,
        rating: 0,
        is_verified: s.status === 'approved',
        store_user_id: Number(s.user_id),
        phone: s.phone || null,
        opening_hours: s.opening_hours || null,
      });
    }

    return res.status(200).json({ success: true, count: merged.length, stores: merged });
  } catch (error) {
    return sendError(res, error, 'Erro ao buscar lojas perto');
  }
};

// ===========================================================================
// Jogadores perto da loja
// ===========================================================================

/**
 * GET /api/stores/me/players-nearby?radius=10000&game=1
 * Jogadores ativos perto da loja (distância arredondada a 500 m, sem coordenadas).
 */
exports.getPlayersNearMyStore = async (req, res) => {
  try {
    const userId = await requireStoreAccount(req);
    const store = await Store.findByUserId(userId);
    if (!store || store.latitude == null || store.longitude == null) {
      throw new HttpError(
        409,
        'Define a localização da loja no perfil para veres os jogadores por perto.',
        'NEEDS_LOCATION'
      );
    }
    const sLat = Number(store.latitude);
    const sLon = Number(store.longitude);
    const parsedRadius = Number(req.query.radius);
    const radius = Number.isFinite(parsedRadius) ? Math.min(Math.max(parsedRadius, 1000), 25000) : 10000;
    const gameFilter = toPositiveInt(req.query.game);

    const rows = await Store.findPlayersNear(sLat, sLon, radius);
    const ids = rows.map((r) => Number(r.user_id));
    const gameRows = await Store.findGamesOf(ids);
    const gamesByUser = new Map();
    for (const g of gameRows) {
      const uid = Number(g.user_id);
      if (!gamesByUser.has(uid)) gamesByUser.set(uid, []);
      gamesByUser.get(uid).push({ id: Number(g.id), name: g.name });
    }

    const all = rows
      .map((r) => {
        const uid = Number(r.user_id);
        const raw = haversineMeters(sLat, sLon, Number(r.lat), Number(r.lon));
        const statusId = Number(r.presence_status_id) || 1;
        return {
          id: uid,
          name: r.name,
          username: r.username || null,
          avatar_url: r.avatar_url || null,
          is_available: statusId === 2,
          status_label: r.status_name || (statusId === 2 ? 'Available to Play' : 'Online'),
          play_style: (r.play_style_code || 'ANY').toLowerCase(),
          games: gamesByUser.get(uid) || [],
          _raw: raw,
        };
      })
      .filter((p) => p._raw <= radius);

    const byGame = {};
    for (const p of all) for (const g of p.games) byGame[g.id] = (byGame[g.id] || 0) + 1;

    const players = all
      .filter((p) => !gameFilter || p.games.some((g) => g.id === gameFilter))
      .sort((a, b) => Number(b.is_available) - Number(a.is_available) || a._raw - b._raw)
      .map(({ _raw, ...p }) => ({ ...p, distance_m: roundedDistance(_raw) }));

    return res.status(200).json({
      success: true,
      radius_m: radius,
      summary: {
        total: all.length,
        available: all.filter((p) => p.is_available).length,
        by_game: byGame,
      },
      players,
    });
  } catch (error) {
    return sendError(res, error, 'Erro ao buscar jogadores perto da loja');
  }
};

// ===========================================================================
// Avaliações
// ===========================================================================

/**
 * POST /api/stores/:userId/rate
 * Body: { stars (0–5), comment (≤300) }. Só jogadores que participaram num
 * torneio terminado desta loja. Uma avaliação por jogador (volta a avaliar = atualiza).
 */
exports.rateStore = async (req, res) => {
  try {
    const raterId = Number(req.user.id);
    const storeUserId = toPositiveInt(req.params.userId);
    if (!storeUserId) throw new HttpError(400, 'ID de loja inválido.');
    if (storeUserId === raterId) throw new HttpError(400, 'Não podes avaliar a tua própria loja.');
    if ((await accountTypeOf(raterId)) !== PLAYER_ACCOUNT_TYPE_ID) {
      throw new HttpError(403, 'Só jogadores podem avaliar lojas.');
    }

    const stars = Number(req.body?.stars);
    if (!Number.isInteger(stars) || stars < 0 || stars > 5) {
      throw new HttpError(400, 'A avaliação deve ser entre 0 e 5 estrelas.');
    }
    const comment = text(req.body?.comment, { field: 'O comentário', max: 300 }) || null;

    const store = await Store.findByUserId(storeUserId);
    if (!store) throw new HttpError(404, 'Loja não encontrada.');

    const tournament = await Store.findRatableTournament(storeUserId, raterId);
    if (!tournament) {
      throw new HttpError(403, 'Só podes avaliar lojas onde já jogaste um torneio.');
    }

    const outcome = await Store.upsertRating({
      storeUserId,
      raterId,
      tournamentId: tournament.id,
      stars,
      comment,
    });

    const [u] = await db.query('SELECT name FROM users WHERE id = ?', [raterId]);
    await Notification.create({
      userId: storeUserId,
      typeId: Notification.TYPE.REVIEW,
      title: `${u[0]?.name || 'Um jogador'} avaliou a tua loja (${stars}/5 ★)`,
      subtitle: comment || `Depois de "${tournament.title}".`,
      actionType: 'STORE_REVIEW',
      referenceId: storeUserId,
    });

    return res.status(200).json({
      success: true,
      message: outcome === 'created' ? 'Obrigado pela avaliação!' : 'Avaliação atualizada.',
    });
  } catch (error) {
    return sendError(res, error, 'Erro ao avaliar loja');
  }
};

exports._internal = { normalizeImageUrl, text, toApiStore, HttpError };
