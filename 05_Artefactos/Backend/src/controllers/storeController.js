const axios = require('axios');
const db = require('../config/data_base');
const Store = require('../models/Store');

const BLOCKED_NAME_PATTERNS = [
  /\bfnac\b/,
  /\bcontinente\b/,
  /\bcex\b/,
  /books/,
];

const NEARBY_CACHE_TTL_MS = 5 * 60 * 1000;
const MAX_CACHE_ENTRIES = 200;
const nearbyStoresCache = new Map();

function isBlockedStoreName(name = '') {
  const normalized = String(name)
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase();

  return BLOCKED_NAME_PATTERNS.some((regex) => regex.test(normalized));
}

function getCacheKey(lat, lon) {
  const rLat = Number(lat).toFixed(2);
  const rLon = Number(lon).toFixed(2);
  return `${rLat}:${rLon}`;
}

function pruneCache() {
  if (nearbyStoresCache.size <= MAX_CACHE_ENTRIES) return;
  const now = Date.now();
  for (const [key, entry] of nearbyStoresCache.entries()) {
    if (entry.expiresAt <= now) {
      nearbyStoresCache.delete(key);
    }
  }
}

exports.getAllStores = async (req, res) => {
  try {
    const stores = await Store.findAll();
    return res.status(200).json(stores);
  } catch (error) {
    console.error('Erro ao listar lojas:', error);
    return res.status(500).json({
      message: 'Erro interno ao buscar lojas.',
      error: error.message,
    });
  }
};

exports.getStoreByUserId = async (req, res) => {
  try {
    const userId = Number(req.params.userId);
    if (!Number.isInteger(userId) || userId <= 0) {
      return res.status(400).json({ message: 'ID de utilizador inválido.' });
    }

    const store = await Store.findByUserId(userId);
    if (!store) {
      return res.status(404).json({
        message: 'Loja não encontrada para este utilizador.',
      });
    }

    return res.status(200).json(store);
  } catch (error) {
    console.error('Erro ao buscar loja:', error);
    return res.status(500).json({
      message: 'Erro interno ao buscar loja.',
      error: error.message,
    });
  }
};

exports.getNearbyStores = async (req, res) => {
  try {
    const { lat, lon } = req.query;

    const parsedLat = parseFloat(lat);
    const parsedLon = parseFloat(lon);

    if (
      Number.isNaN(parsedLat) ||
      Number.isNaN(parsedLon) ||
      Math.abs(parsedLat) > 90 ||
      Math.abs(parsedLon) > 180
    ) {
      return res.status(400).json({
        message: 'Latitude e longitude válidas são obrigatórias.',
      });
    }

    const apiKey = process.env.GOOGLE_MAPS_API_KEY;
    if (!apiKey) {
      return res.status(500).json({
        message: 'Chave da API do Google Maps não configurada no servidor.',
      });
    }

    const cacheKey = getCacheKey(parsedLat, parsedLon);
    const cached = nearbyStoresCache.get(cacheKey);
    if (cached && cached.expiresAt > Date.now()) {
      return res.status(200).json({
        success: true,
        count: cached.stores.length,
        stores: cached.stores,
        cached: true,
      });
    }

    const searchQueries = [
      'lojas tcg',
      'card game store',
      'mercadia games',
      'versus game center',
    ];

    const url = 'https://places.googleapis.com/v1/places:searchText';
    const headers = {
      'Content-Type': 'application/json',
      'X-Goog-Api-Key': apiKey,
      'X-Goog-FieldMask':
        'places.id,places.displayName,places.formattedAddress,places.location,places.rating',
    };

    const requests = searchQueries.map((q) =>
      axios.post(
        url,
        {
          textQuery: q,
          locationBias: {
            circle: {
              center: {
                latitude: parsedLat,
                longitude: parsedLon,
              },
              radius: 15000.0,
            },
          },
        },
        {
          headers,
          timeout: 6000,
        }
      )
    );

    const results = await Promise.allSettled(requests);
    const uniqueStoresMap = new Map();

    results.forEach((result, index) => {
      if (result.status === 'rejected') {
        const err = result.reason;
        console.error(
          `Erro na query ${searchQueries[index]} (Places New):`,
          err?.response?.data || err?.message
        );
        return;
      }

      const places = result.value?.data?.places;
      if (!Array.isArray(places)) return;

      for (const place of places) {
        if (!place?.id) continue;
        if (isBlockedStoreName(place.displayName?.text)) continue;

        const pLat = place.location?.latitude;
        const pLon = place.location?.longitude;
        if (typeof pLat !== 'number' || typeof pLon !== 'number') continue;

        if (!uniqueStoresMap.has(place.id)) {
          uniqueStoresMap.set(place.id, {
            id: place.id,
            name: place.displayName?.text || 'Loja TCG',
            lat: pLat,
            lon: pLon,
            address: place.formattedAddress || 'Morada comercial',
            rating: place.rating || 0.0,
            is_verified: false,
          });
        }
      }
    });

    const stores = Array.from(uniqueStoresMap.values());

    pruneCache();
    nearbyStoresCache.set(cacheKey, {
      stores,
      expiresAt: Date.now() + NEARBY_CACHE_TTL_MS,
    });

    return res.status(200).json({
      success: true,
      count: stores.length,
      stores,
    });
  } catch (error) {
    console.error(
      'Erro ao consultar a nova Google Places API:',
      error.response?.data || error.message
    );
    return res.status(500).json({
      message: 'Erro interno ao buscar lojas no Google Maps.',
      error: error.response?.data || error.message,
    });
  }
};

exports.claimStore = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const { storeMapId, phone, openingHours, storeName, address } = req.body;

    if (!storeMapId) {
      return res.status(400).json({
        message: 'Store Map ID é obrigatório.',
      });
    }

    await Store.create({
      user_id: userId,
      store_map_id: storeMapId,
      store_name: storeName || 'Loja Parceira',
      address: address || 'Morada não especificada',
      phone: phone || '',
      opening_hours: openingHours || '',
      status: 'approved',
    });

    return res.status(201).json({
      success: true,
      message: 'Loja reivindicada com sucesso! Agora és o gestor oficial.',
    });
  } catch (error) {
    console.error('Erro ao reivindicar loja:', error);
    return res.status(500).json({
      message: 'Erro interno ao reivindicar loja.',
      error: error.message,
    });
  }
};

exports.updateMyStore = async (req, res) => {
  const conn = await db.getConnection();
  try {
    const userId = Number(req.user.id);
    const {
      store_name,
      storeName,
      address,
      phone,
      opening_hours,
      openingHours,
      avatar_url,
    } = req.body;

    const finalStoreName = String(store_name ?? storeName ?? '').trim();
    const finalAddress = String(address ?? '').trim();

    if (!finalStoreName || !finalAddress) {
      return res.status(400).json({
        message: 'Nome da loja e morada são obrigatórios.',
      });
    }

    const rawPhone = phone !== undefined ? String(phone).trim() : null;
    const finalPhone = rawPhone && rawPhone.length > 0 ? rawPhone : null;

    const rawHours =
      opening_hours !== undefined || openingHours !== undefined
        ? String(opening_hours ?? openingHours).trim()
        : null;
    const finalHours = rawHours && rawHours.length > 0 ? rawHours : null;

    await conn.beginTransaction();

    const [existing] = await conn.query(
      'SELECT id FROM stores WHERE user_id = ?',
      [userId]
    );

    if (existing.length > 0) {
      await conn.query(
        `UPDATE stores
         SET store_name = ?, address = ?, phone = ?, opening_hours = ?
         WHERE user_id = ?`,
        [finalStoreName, finalAddress, finalPhone, finalHours, userId]
      );
    } else {
      await conn.query(
        `INSERT INTO stores (user_id, store_name, address, phone, opening_hours, status)
         VALUES (?, ?, ?, ?, ?, 'approved')`,
        [userId, finalStoreName, finalAddress, finalPhone, finalHours]
      );
    }

    if (avatar_url !== undefined) {
      await conn.query(
        'UPDATE users SET name = ?, avatar_url = ? WHERE id = ?',
        [finalStoreName, avatar_url || null, userId]
      );
    } else {
      await conn.query(
        'UPDATE users SET name = ? WHERE id = ?',
        [finalStoreName, userId]
      );
    }

    await conn.commit();

    const updatedStore = await Store.findByUserId(userId);

    return res.status(200).json({
      success: true,
      message: 'Perfil da loja atualizado com sucesso.',
      store: updatedStore,
    });
  } catch (error) {
    await conn.rollback();
    console.error('Erro ao atualizar perfil da loja:', error);
    return res.status(500).json({
      message: 'Erro interno ao atualizar perfil da loja.',
      error: error.message,
    });
  } finally {
    conn.release();
  }
};
