/**
 * Sugestão de loja para uma partida: escolhe a loja do mapa (OSM) mais perto do
 * ponto médio das localizações aproximadas dos jogadores (até 15 km).
 */
const Match = require('../models/Match');
const { haversineMeters } = require('../utils/geo');

// Procura lojas até 15 km do ponto médio dos jogadores
const SEARCH_RADIUS_M = 15000;
// Se não houver localização/loja, só volta a tentar passados 10 min
const RETRY_AFTER_MS = 10 * 60 * 1000;
const lastAttempt = new Map();

/**
 * Para cada partida ativa ainda sem loja sugerida, escolhe a loja do mapa (OSM)
 * mais perto do ponto médio das localizações aproximadas dos jogadores.
 * Só o servidor vê as localizações; o app recebe apenas a loja.
 * Devolve quantas partidas receberam loja.
 */
async function suggestStores(matchIds) {
  const pending = await Match.findNeedingStoreSuggestion(matchIds);
  const now = Date.now();
  let assigned = 0;

  for (const matchId of pending) {
    if (now - (lastAttempt.get(matchId) || 0) < RETRY_AFTER_MS) continue;
    lastAttempt.set(matchId, now);

    const locations = await Match.findParticipantLocations(matchId);
    if (!locations.length) continue;

    const center = {
      lat: locations.reduce((a, l) => a + l.lat, 0) / locations.length,
      lon: locations.reduce((a, l) => a + l.lon, 0) / locations.length,
    };

    const stores = await Match.findStoresAround(center.lat, center.lon, SEARCH_RADIUS_M);
    let best = null;
    for (const store of stores) {
      const d = haversineMeters(center.lat, center.lon, store.lat, store.lon);
      if (d <= SEARCH_RADIUS_M && (!best || d < best.d)) best = { id: store.id, d };
    }
    if (best) {
      await Match.setSuggestedStore(matchId, best.id);
      lastAttempt.delete(matchId);
      assigned += 1;
    }
  }
  return assigned;
}

module.exports = { suggestStores };
