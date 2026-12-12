/**
 * Distância em linha reta (em metros) entre dois pontos geográficos
 * (fórmula de Haversine).
 */
function haversineMeters(lat1, lon1, lat2, lon2) {
  const R = 6371000;
  const toRad = (d) => (d * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(a));
}

/**
 * Arredonda a distância em patamares de 500 m (mínimo 500 m), para nunca
 * expor a distância exata entre jogadores.
 */
function roundedDistance(meters) {
  return Math.max(500, Math.round(meters / 500) * 500);
}

module.exports = { haversineMeters, roundedDistance };
