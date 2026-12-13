import '../../services/shared/tournament_service.dart';

class TournamentController {
  static Future<bool> createCasualTournament({
    required int organizerId,
    required int gameId,
    required String title,
    required String? description,
    required String locationName,
    required String startTime,
    required int maxSlots,
    required bool isPrivate,
  }) async {
    final bodyData = {
      'organizer_id': organizerId,
      'type_id': 2,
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
    return response != null && response['success'] == true;
  }

  static Future<List<dynamic>> getTournamentsList() async {
    return await TournamentService.fetchTournaments();
  }

  static Future<bool> joinTournament(int tournamentId, int userId) async {
    final response = await TournamentService.post(
      '/tournaments/$tournamentId/join',
      {'user_id': userId},
    );
    return response != null && response['success'] == true;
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

  static Future<bool> updateTournament({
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
    return response != null && response['success'] == true;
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

  static Future<bool> deleteTournament(int tournamentId) async {
    final response = await TournamentService.delete('/tournaments/$tournamentId');
    return response != null && response['success'] == true;
  }
}
