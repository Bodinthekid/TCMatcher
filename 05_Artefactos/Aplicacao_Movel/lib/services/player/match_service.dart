import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../models/player/match_models.dart';

import '../shared/api_http_client.dart';
import '../shared/auth_services.dart';

/// Resposta do chat da mesa.
class MatchChatPage {
  final bool canSend;
  final List<Map<String, dynamic>> messages;

  const MatchChatPage({required this.canSend, required this.messages});
}

/// Acesso aos endpoints `/api/matches/...`.
class MatchService {
  static String get _baseUrl => ApiHttpClient.baseUrl;

  static Map<String, String> get _headers =>
      ApiHttpClient.authHeaders(AuthService.currentToken);

  /// Cria a partida e convida os jogadores. Devolve o id da partida.
  static Future<int> createMatch({
    required int formatId,
    required List<int> invitedUserIds,
    required String origin,
    required String playStyle,
    required String startTime,
  }) async {
    final response = await ApiHttpClient.send(
      () => http.post(
        Uri.parse('$_baseUrl/matches'),
        headers: _headers,
        body: jsonEncode({
          'format_id': formatId,
          'invited_user_ids': invitedUserIds,
          'origin': origin,
          'play_style': playStyle,
          'start_time': startTime,
        }),
      ),
    );
    final data = ApiHttpClient.parseResponse(
      response,
      201,
      'Could not send the challenge.',
    );
    return int.tryParse('${data['match_id']}') ?? 0;
  }

  static Future<List<ActiveMatch>> fetchActiveMatches() async {
    final response = await ApiHttpClient.send(
      () => http.get(Uri.parse('$_baseUrl/matches/active'), headers: _headers),
    );
    final data = ApiHttpClient.parseResponse(
      response,
      200,
      'Could not load your matches.',
    );
    final raw = data['matches'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((m) => ActiveMatch.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  static Future<void> _action(int matchId, String action, String error) async {
    final response = await ApiHttpClient.send(
      () => http.post(
        Uri.parse('$_baseUrl/matches/$matchId/$action'),
        headers: _headers,
      ),
    );
    ApiHttpClient.parseResponse(response, 200, error);
  }

  static Future<void> accept(int matchId) =>
      _action(matchId, 'accept', 'Could not accept the invite.');

  static Future<void> decline(int matchId) =>
      _action(matchId, 'decline', 'Could not decline the invite.');

  static Future<void> start(int matchId) =>
      _action(matchId, 'start', 'Could not start the match.');

  static Future<void> cancel(int matchId) =>
      _action(matchId, 'cancel', 'Could not cancel the match.');

  /// Mensagens do chat da mesa a partir de `afterId` (0 = todas).
  static Future<MatchChatPage> fetchChat(int matchId, {int afterId = 0}) async {
    final uri = Uri.parse('$_baseUrl/matches/$matchId/messages')
        .replace(queryParameters: {'after_id': '$afterId'});
    final response = await ApiHttpClient.send(
      () => http.get(uri, headers: _headers),
    );
    final data = ApiHttpClient.parseResponse(
      response,
      200,
      'Could not load the table chat.',
    );
    final raw = data['messages'];
    return MatchChatPage(
      canSend: data['can_send'] == true,
      messages: raw is List
          ? raw.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList()
          : const [],
    );
  }

  static Future<void> sendChat(int matchId, String content) async {
    final response = await ApiHttpClient.send(
      () => http.post(
        Uri.parse('$_baseUrl/matches/$matchId/messages'),
        headers: _headers,
        body: jsonEncode({'content': content}),
      ),
    );
    ApiHttpClient.parseResponse(response, 201, 'Could not send the message.');
  }
}
