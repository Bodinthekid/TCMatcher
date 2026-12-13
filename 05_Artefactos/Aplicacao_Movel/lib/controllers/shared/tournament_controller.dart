import '../../services/shared/tournament_service.dart';

/// Resultado de uma ação: sucesso + a mensagem do servidor (para mostrar ao utilizador).
typedef TournamentActionResult = ({bool success, String? message});

TournamentActionResult _result(dynamic response, String networkError) {
  if (response is! Map) return (success: false, message: networkError);
  return (
    success: response['success'] == true,
    message: response['message']?.toString(),
  );
}

const _networkError = 'Could not reach the server. Check your connection.';

class TournamentController {
  static Future<TournamentActionResult> createCasualTournament({
    required int organizerId,
    required int gameId,
    required String title,
    required String? description,
    required String locationName,
    required String startTime,
    required int maxSlots,
    required bool isPrivate,
    int typeId = 2,
    double? latitude,
    double? longitude,
  }) async {
    final bodyData = {
      'type_id': typeId,
      if (latitude != null && longitude != null) ...{
        'latitude': latitude,
        'longitude': longitude,
      },
      'game_id': gameId,
      'title': title,
      'description': description,
      'location_name': locationName,
      'start_time': startTime,
      'max_slots': maxSlots,
      'entry_fee': 0.00,
      'is_private': isPrivate ? 1 : 0,
    };

    final response = await TournamentService.postTournament(bodyData);
    return _result(response, _networkError);
  }

  static Future<List<dynamic>> getTournamentsList() async {
    return await TournamentService.fetchTournaments();
  }

  static Future<TournamentActionResult> joinTournament(int tournamentId) async {
    final response = await TournamentService.post('/tournaments/$tournamentId/join', {});
    return _result(response, _networkError);
  }

  static Future<List<Map<String, dynamic>>> getTournamentParticipants(
    int tournamentId,
  ) async {
    try {
      final response = await TournamentService.get(
        '/tournaments/$tournamentId/participants',
      );

      if (response == null) return [];

      final dynamic rawList = response is Map<String, dynamic>
          ? (response['participants'] ?? response['data'] ?? const [])
          : response;

      if (rawList is! List) return [];

      return rawList
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<TournamentActionResult> updateTournament({
    required int tournamentId,
    required String title,
    required String? description,
    required String locationName,
  }) async {
    final response = await TournamentService.put(
      '/tournaments/$tournamentId',
      {
        'title': title,
        'description': description,
        'location_name': locationName,
      },
    );
    return _result(response, _networkError);
  }

  static Future<({bool success, String? message})> finishTournament({
    required int tournamentId,
    required List<Map<String, dynamic>> placements,
  }) async {
    final response = await TournamentService.post(
      '/tournaments/$tournamentId/finish',
      {'placements': placements},
    );
    final ok = response is Map && response['success'] == true;
    final msg = response is Map ? response['message']?.toString() : null;
    return (success: ok, message: msg);
  }

  static Future<TournamentActionResult> deleteTournament(int tournamentId) async {
    final response = await TournamentService.delete('/tournaments/$tournamentId');
    return _result(response, _networkError);
  }
}
