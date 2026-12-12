import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../models/player/match_preferences_model.dart';
import '../../models/player/matchmaking_models.dart';
import '../shared/api_http_client.dart';
import '../shared/auth_services.dart';

/// Acesso aos endpoints `/api/matchmaking/...`.
class MatchmakingService {
  // Preferências guardadas em memória durante a sessão.
  MatchPreferencesModel _currentPreferences = const MatchPreferencesModel();

  Future<MatchPreferencesModel> fetchPreferences() async => _currentPreferences;

  Future<void> savePreferences(MatchPreferencesModel preferences) async {
    _currentPreferences = preferences;
  }

  String get _baseUrl => ApiHttpClient.baseUrl;

  Map<String, String> get _headers =>
      ApiHttpClient.authHeaders(AuthService.currentToken);

  /// Formatos de todos os jogos.
  Future<List<GameFormat>> fetchFormats() async {
    final response = await ApiHttpClient.send(
      () => http.get(Uri.parse('$_baseUrl/matchmaking/formats'), headers: _headers),
    );
    final data = ApiHttpClient.parseResponse(
      response,
      200,
      'Could not load game formats.',
    );
    final raw = data['formats'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((f) => GameFormat.fromJson(Map<String, dynamic>.from(f)))
        .toList();
  }

  /// Jogadores disponíveis perto, segundo as preferências.
  /// Lança [MatchmakingLocationRequired] se a localização não estiver ativa.
  Future<List<MatchmakingPlayer>> fetchCandidates(
    MatchPreferencesModel prefs,
  ) async {
    final query = <String, String>{
      'game_id': '${prefs.gameId}',
      'radius_km': '${prefs.distanceKm}',
      'play_style': prefs.playStyle.apiValue,
      if (prefs.formatId != null) 'format_id': '${prefs.formatId}',
    };
    final uri = Uri.parse('$_baseUrl/matchmaking/candidates')
        .replace(queryParameters: query);

    final response = await ApiHttpClient.send(
      () => http.get(uri, headers: _headers),
    );

    if (response.statusCode == 403) {
      String message = 'Turn on "Available to play" to see players near you.';
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['code'] == 'LOCATION_REQUIRED') {
          throw MatchmakingLocationRequired(message);
        }
        if (decoded is Map && decoded['message'] is String) {
          message = decoded['message'] as String;
        }
      } on FormatException {
        // Corpo inválido: usa a mensagem padrão.
      }
      throw Exception(message);
    }

    final data = ApiHttpClient.parseResponse(
      response,
      200,
      'Could not load available players.',
    );
    return _parsePlayers(data['candidates']);
  }

  /// Busca jogadores por nome ou @username (mínimo 2 carateres).
  Future<List<MatchmakingPlayer>> searchPlayers(String query) async {
    final uri = Uri.parse('$_baseUrl/matchmaking/players/search')
        .replace(queryParameters: {'q': query});
    final response = await ApiHttpClient.send(
      () => http.get(uri, headers: _headers),
    );
    final data = ApiHttpClient.parseResponse(
      response,
      200,
      'Could not search players.',
    );
    return _parsePlayers(data['players']);
  }

  List<MatchmakingPlayer> _parsePlayers(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((p) => MatchmakingPlayer.fromJson(Map<String, dynamic>.from(p)))
        .toList();
  }
}
