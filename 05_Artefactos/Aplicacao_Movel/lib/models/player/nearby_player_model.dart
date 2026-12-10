import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Modelo que representa um jogador ativo por perto retornado por
/// `GET /api/players/nearby` (coordenadas e distância já aproximadas no backend).
class NearbyPlayerModel {
  /// ID em String (útil para keys de widgets ou comparações rápidas).
  final String id;

  /// ID numérico real do utilizador para navegar para `ProfileScreen(userId: ...)`.
  final int userId;

  final String name;
  final String? avatarUrl;

  /// Coordenadas aproximadas (centro da célula de 500 m) para posicionar no mapa.
  final double lat;
  final double lon;

  final double distanceMeters;
  final bool isReady;

  /// Jogo opcional (ex.: 'pokemon', 'magic') caso o backend envie no JSON.
  final String game;

  const NearbyPlayerModel({
    required this.id,
    required this.userId,
    required this.name,
    this.avatarUrl,
    required this.lat,
    required this.lon,
    required this.distanceMeters,
    required this.isReady,
    required this.game,
  });

  /// Converte o JSON de um item de `players` num [NearbyPlayerModel].
  factory NearbyPlayerModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'] ?? json['user_id'];
    final parsedUserId =
        rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0;

    final rawLat = json['lat'];
    final parsedLat = rawLat is num
        ? rawLat.toDouble()
        : double.tryParse(rawLat?.toString() ?? '') ?? 0.0;

    final rawLon = json['lon'];
    final parsedLon = rawLon is num
        ? rawLon.toDouble()
        : double.tryParse(rawLon?.toString() ?? '') ?? 0.0;

    // Aceita `avatar_url` (padrão em `users`) ou `avatar` como fallback
    final rawAvatar = (json['avatar_url'] ?? json['avatar'])?.toString().trim();

    return NearbyPlayerModel(
      id: parsedUserId > 0 ? parsedUserId.toString() : (rawId?.toString() ?? ''),
      userId: parsedUserId,
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? (json['name'] as String).trim()
          : 'Jogador',
      avatarUrl: _resolveAvatarUrl(rawAvatar),
      lat: parsedLat,
      lon: parsedLon,
      distanceMeters: (json['distance_m'] as num?)?.toDouble() ?? 500,
      isReady: (json['is_ready'] as bool?) ?? true,
      game: (json['game'] as String?) ?? '',
    );
  }

  /// Converte caminhos relativos (ex.: `/uploads/avatars/foto.jpg`) numa URL completa
  /// usando a raiz do servidor definida em `API_BASE_URL`.
  static String? _resolveAvatarUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.isEmpty) return null;
    if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
      return rawUrl;
    }

    final apiBase = dotenv.env['API_BASE_URL'] ?? '';
    if (apiBase.isEmpty) return rawUrl;

    // Remove `/api` final caso `API_BASE_URL` termine com `/api`
    final origin = apiBase.endsWith('/api')
        ? apiBase.substring(0, apiBase.length - 4)
        : apiBase;

    return rawUrl.startsWith('/') ? '$origin$rawUrl' : '$origin/$rawUrl';
  }

  /// Formata a distância aproximada para exibição na UI ('500m' ou '1.5km').
  String get distanceLabel {
    if (distanceMeters < 1000) return '${distanceMeters.round()}m';
    return '${(distanceMeters / 1000).toStringAsFixed(1)}km';
  }

  /// Indica se existem coordenadas válidas para desenhar no mapa.
  bool get hasValidCoordinates =>
      lat != 0.0 && lon != 0.0 && lat.abs() <= 90 && lon.abs() <= 180;
}