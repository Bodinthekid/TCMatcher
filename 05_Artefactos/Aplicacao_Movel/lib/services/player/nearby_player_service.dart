import 'dart:async';
import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../../models/player/nearby_player_model.dart';
import '../shared/api_http_client.dart';
import '../shared/auth_services.dart';

/// Camada de serviço responsável por obter a localização atual do dispositivo
/// (apenas quando o utilizador está em modo `availableToPlay` ou `online`) e
/// comunicar com os endpoints de jogadores próximos no backend:
/// - `PUT /api/players/me/location`
/// - `DELETE /api/players/me/location`
/// - `GET /api/players/nearby`
class NearbyPlayerService {
  /// Lê o URL base da API a partir do `.env` (ex.: `http://192.168.1.68:3000/api`)
  /// e remove barras finais duplicadas caso existam.
  static String get _baseUrl => ApiHttpClient.baseUrl;

  /// Monta os cabeçalhos HTTP autenticados com o token JWT da sessão atual.
  /// Garante que o token existe antes de fazer qualquer pedido protegido.
  static Map<String, String> _authHeaders() {
    final String? token = AuthService.currentToken;
    if (token == null || token.trim().isEmpty) {
      throw Exception('Sessão não autenticada. Inicia sessão novamente.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${token.trim()}',
    };
  }

  /// Verifica se o GPS do dispositivo está ligado e se há permissão concedida
  /// antes de ler a posição atual.
  static Future<Position> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Ativa o GPS/localização do dispositivo.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw Exception('Permissão de localização negada.');
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Permissão de localização bloqueada nas definições do dispositivo.',
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
      ),
    );
  }

  /// Envia ou atualiza a localização e o estado de presença do jogador
  /// autenticado no backend (`PUT /api/players/me/location`).
  /// O servidor aplica a aproximação (500 m) e persiste o estado em
  /// `player_presence` (`'available_to_play'`, `'online'` ou `'offline'`).
  static Future<void> updateMyLocation({
    required double lat,
    required double lon,
    String? game,
    String? presenceMode,
  }) async {
    final uri = Uri.parse('$_baseUrl/players/me/location');
    final normalizedMode = presenceMode?.trim().toLowerCase();
    final body = <String, dynamic>{
      'lat': lat,
      'lon': lon,
      if (game != null && game.trim().isNotEmpty) 'game': game.trim(),
      'presence_mode':
          (normalizedMode != null && normalizedMode.isNotEmpty)
              ? normalizedMode
              : 'online',
    };

    try {
      final response = await http
          .put(
            uri,
            headers: _authHeaders(),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        final data = _decodeMap(response.body);
        throw Exception(
          data?['message'] ??
              'Erro ao atualizar localização (${response.statusCode}).',
        );
      }
    } on TimeoutException {
      throw Exception('Tempo esgotado ao atualizar a localização.');
    } on http.ClientException catch (e) {
      throw Exception('Erro de rede ao enviar localização: ${e.message}');
    }
  }

  /// Marca o utilizador como `offline` na presença e remove a localização ativa
  /// (`DELETE /api/players/me/location`) quando desativa a partilha, passa
  /// para `offline` ou vai para segundo plano estando apenas `online`.
  static Future<void> stopSharingLocation() async {
    final uri = Uri.parse('$_baseUrl/players/me/location');

    try {
      final response = await http
          .delete(uri, headers: _authHeaders())
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        final data = _decodeMap(response.body);
        throw Exception(
          data?['message'] ??
              'Erro ao parar partilha de localização (${response.statusCode}).',
        );
      }
    } on TimeoutException {
      throw Exception('Tempo esgotado ao parar a partilha de localização.');
    } on http.ClientException catch (e) {
      throw Exception('Erro de rede ao parar partilha: ${e.message}');
    }
  }

  /// Busca a lista de jogadores ativos por perto (`GET /api/players/nearby?radius=...`).
  /// Quando o backend retorna `403` (reciprocidade ainda não ativa ou offline),
  /// devolve lista vazia.
  static Future<List<NearbyPlayerModel>> fetchNearbyPlayers({
    int radiusMeters = 5000,
    String? game,
  }) async {
    final clampedRadius = radiusMeters.clamp(500, 10000);
    final queryParams = <String, String>{
      'radius': '$clampedRadius',
      if (game != null && game.trim().isNotEmpty) 'game': game.trim(),
    };
    final uri = Uri.parse('$_baseUrl/players/nearby')
        .replace(queryParameters: queryParams);

    try {
      final response = await http
          .get(uri, headers: _authHeaders())
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 403) {
        return const [];
      }

      final data = _decodeMap(response.body);
      if (response.statusCode != 200 || data == null) {
        throw Exception(
          data?['message'] ??
              'Erro ao buscar jogadores próximos (${response.statusCode}).',
        );
      }

      final rawPlayers = data['players'];
      if (rawPlayers is! List) {
        return const [];
      }

      return rawPlayers
          .whereType<Map<String, dynamic>>()
          .map(NearbyPlayerModel.fromJson)
          .where((player) => player.userId > 0)
          .toList();
    } on TimeoutException {
      throw Exception('Tempo esgotado ao carregar jogadores próximos.');
    } on http.ClientException catch (e) {
      throw Exception('Erro de rede ao carregar jogadores: ${e.message}');
    }
  }

  /// Converte com segurança o corpo JSON da resposta num `Map<String, dynamic>`.
  static Map<String, dynamic>? _decodeMap(String rawBody) {
    if (rawBody.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(rawBody);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }
}