import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../models/store/store_profile_data.dart';
import '../../models/store/tcg_store_model.dart';
import '../shared/api_http_client.dart';
import '../shared/auth_services.dart';

/// Erro com a mensagem do servidor (e um código opcional, ex.: NEEDS_LOCATION).
class StoreApiException implements Exception {
  final String message;
  final String? code;
  const StoreApiException(this.message, {this.code});
  @override
  String toString() => message;
}

/// Jogador perto da loja (sem coordenadas: só a distância arredondada).
class StoreNearbyPlayer {
  final int id;
  final String name;
  final String? username;
  final String? avatarUrl;
  final bool isAvailable;
  final String statusLabel;
  final String playStyle;
  final List<({int id, String name})> games;
  final int distanceMeters;

  const StoreNearbyPlayer({
    required this.id,
    required this.name,
    required this.username,
    required this.avatarUrl,
    required this.isAvailable,
    required this.statusLabel,
    required this.playStyle,
    required this.games,
    required this.distanceMeters,
  });

  String get distanceLabel => distanceMeters < 1000
      ? '$distanceMeters m'
      : '${(distanceMeters / 1000).toStringAsFixed(1)} km';

  factory StoreNearbyPlayer.fromJson(Map<String, dynamic> j) => StoreNearbyPlayer(
        id: (j['id'] as num?)?.toInt() ?? 0,
        name: (j['name'] ?? 'Player').toString(),
        username: j['username']?.toString(),
        avatarUrl: j['avatar_url']?.toString(),
        isAvailable: j['is_available'] == true,
        statusLabel: (j['status_label'] ?? 'Online').toString(),
        playStyle: (j['play_style'] ?? 'any').toString(),
        games: (j['games'] is List ? j['games'] as List : const [])
            .whereType<Map>()
            .map((g) => (id: (g['id'] as num?)?.toInt() ?? 0, name: (g['name'] ?? '').toString()))
            .toList(),
        distanceMeters: (j['distance_m'] as num?)?.toInt() ?? 500,
      );
}

class StoreNearbyPlayersResult {
  final int total;
  final int available;
  final Map<int, int> byGame;
  final List<StoreNearbyPlayer> players;

  const StoreNearbyPlayersResult({
    required this.total,
    required this.available,
    required this.byGame,
    required this.players,
  });
}

class StoreService {
  static String get baseUrl => ApiHttpClient.baseUrl;

  static Map<String, String> get _auth => ApiHttpClient.authHeaders(AuthService.currentToken);

  /// Cabeçalhos com sessão se existir (perfil público funciona sem sessão).
  static Map<String, String> get _optionalAuth {
    final token = AuthService.currentToken;
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static Map<String, dynamic> _decode(http.Response response, String fallback) {
    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      throw StoreApiException('Resposta inválida do servidor (HTTP ${response.statusCode}).');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final msg = data is Map ? data['message']?.toString() : null;
      final code = data is Map ? data['code']?.toString() : null;
      throw StoreApiException(msg == null || msg.isEmpty ? fallback : msg, code: code);
    }
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  // ---------------------------------------------------------------------------
  // Mapa dos jogadores
  // ---------------------------------------------------------------------------

  static Future<List<TcgStoreModel>> getNearbyStores(double lat, double lon) async {
    try {
      final url = Uri.parse('$baseUrl/stores/nearby?lat=$lat&lon=$lon');
      final response = await ApiHttpClient.send(() => http.get(url));
      final data = _decode(response, 'Erro ao carregar lojas próximas.');
      final rawStores = data['stores'];
      if (rawStores is! List) return [];
      return rawStores
          .whereType<Map>()
          .map((j) => TcgStoreModel.fromJson(Map<String, dynamic>.from(j)))
          .toList();
    } catch (e) {
      debugPrint('Erro no StoreService: $e');
      return [];
    }
  }

  // ---------------------------------------------------------------------------
  // Perfil
  // ---------------------------------------------------------------------------

  /// Perfil da loja da sessão (inclui torneios privados e estado de verificação).
  static Future<StoreProfileData> fetchMyStore() async {
    final response = await ApiHttpClient.send(
      () => http.get(Uri.parse('$baseUrl/stores/me'), headers: _auth),
    );
    final data = _decode(response, 'Não foi possível carregar a loja.');
    return StoreProfileData.fromApiJson(Map<String, dynamic>.from(data['store'] as Map));
  }

  /// Perfil público de uma loja (com "posso avaliar" se houver sessão).
  static Future<StoreProfileData> fetchStoreProfile(int storeUserId) async {
    final response = await ApiHttpClient.send(
      () => http.get(Uri.parse('$baseUrl/stores/$storeUserId/profile'), headers: _optionalAuth),
    );
    final data = _decode(response, 'Não foi possível carregar a loja.');
    return StoreProfileData.fromApiJson(Map<String, dynamic>.from(data['store'] as Map));
  }

  /// Guarda o perfil. Devolve o perfil atualizado.
  static Future<StoreProfileData> updateMyStore(Map<String, dynamic> body) async {
    final response = await ApiHttpClient.send(
      () => http.put(Uri.parse('$baseUrl/stores/me'), headers: _auth, body: jsonEncode(body)),
    );
    final data = _decode(response, 'Não foi possível guardar a loja.');
    return StoreProfileData.fromApiJson(Map<String, dynamic>.from(data['store'] as Map));
  }

  /// Envia o banner. Devolve o caminho guardado (/uploads/banners/...).
  static Future<String> uploadBanner(File file) async {
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/stores/me/banner'))
      ..headers['Authorization'] = 'Bearer ${AuthService.currentToken ?? ''}'
      ..files.add(await http.MultipartFile.fromPath('banner', file.path));
    final streamed = await request.send().timeout(const Duration(seconds: 30));
    final response = await http.Response.fromStream(streamed);
    final data = _decode(response, 'Falha ao enviar o banner.');
    final url = data['banner_url']?.toString();
    if (url == null || url.isEmpty) throw const StoreApiException('O servidor não devolveu o banner.');
    return url;
  }

  /// Liga a loja a um sítio do Google Maps (fica à espera de aprovação).
  static Future<StoreProfileData> claimPlace({
    required String placeId,
    required String name,
    required String address,
    required double lat,
    required double lon,
  }) async {
    final response = await ApiHttpClient.send(
      () => http.post(
        Uri.parse('$baseUrl/stores/me/claim'),
        headers: _auth,
        body: jsonEncode({'place_id': placeId, 'name': name, 'address': address, 'lat': lat, 'lon': lon}),
      ),
    );
    final data = _decode(response, 'Não foi possível ligar a loja ao mapa.');
    return StoreProfileData.fromApiJson(Map<String, dynamic>.from(data['store'] as Map));
  }

  // ---------------------------------------------------------------------------
  // Jogadores perto e avaliações
  // ---------------------------------------------------------------------------

  static Future<StoreNearbyPlayersResult> fetchPlayersNearMyStore({int radiusMeters = 10000, int? gameId}) async {
    final query = 'radius=$radiusMeters${gameId != null ? '&game=$gameId' : ''}';
    final response = await ApiHttpClient.send(
      () => http.get(Uri.parse('$baseUrl/stores/me/players-nearby?$query'), headers: _auth),
    );
    final data = _decode(response, 'Não foi possível carregar os jogadores.');
    final summary = data['summary'] is Map ? data['summary'] as Map : const {};
    final byGameRaw = summary['by_game'] is Map ? summary['by_game'] as Map : const {};
    return StoreNearbyPlayersResult(
      total: (summary['total'] as num?)?.toInt() ?? 0,
      available: (summary['available'] as num?)?.toInt() ?? 0,
      byGame: {
        for (final e in byGameRaw.entries)
          int.tryParse(e.key.toString()) ?? 0: (e.value as num?)?.toInt() ?? 0,
      },
      players: (data['players'] is List ? data['players'] as List : const [])
          .whereType<Map>()
          .map((j) => StoreNearbyPlayer.fromJson(Map<String, dynamic>.from(j)))
          .toList(),
    );
  }

  /// Avalia uma loja. Devolve a mensagem do servidor.
  static Future<String> rateStore(int storeUserId, {required int stars, String? comment}) async {
    final response = await ApiHttpClient.send(
      () => http.post(
        Uri.parse('$baseUrl/stores/$storeUserId/rate'),
        headers: _auth,
        body: jsonEncode({'stars': stars, 'comment': comment ?? ''}),
      ),
    );
    final data = _decode(response, 'Não foi possível enviar a avaliação.');
    return (data['message'] ?? 'Obrigado pela avaliação!').toString();
  }
}
