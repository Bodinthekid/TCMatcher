import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../models/player/match_models.dart';
import '../shared/api_http_client.dart';
import '../shared/auth_services.dart';

class MatchChatPage {
  final bool canSend;
  final List<Map<String, dynamic>> messages;

  const MatchChatPage({required this.canSend, required this.messages});
}

class MatchReportResult {
  final String matchStatus;
  final ActiveMatch? match;

  const MatchReportResult({required this.matchStatus, this.match});
}

class MatchService {
  static String get _baseUrl => ApiHttpClient.baseUrl;

  static Map<String, String> get _headers =>
      ApiHttpClient.authHeaders(AuthService.currentToken);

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

  static Future<ActiveMatch?> fetchMatchById(int matchId) async {
    final response = await ApiHttpClient.send(
      () => http.get(Uri.parse('$_baseUrl/matches/$matchId'), headers: _headers),
    );
    final data = ApiHttpClient.parseResponse(
      response,
      200,
      'Could not load match details.',
    );
    final raw = data['match'];
    if (raw is! Map) return null;
    return ActiveMatch.fromJson(Map<String, dynamic>.from(raw));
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

  static Future<ActiveMatch?> finish(int matchId) async {
    final response = await ApiHttpClient.send(
      () => http.post(
        Uri.parse('$_baseUrl/matches/$matchId/finish'),
        headers: _headers,
      ),
    );
    final data = ApiHttpClient.parseResponse(
      response,
      200,
      'Could not finish the match.',
    );
    final raw = data['match'];
    return raw is Map ? ActiveMatch.fromJson(Map<String, dynamic>.from(raw)) : null;
  }

  static Future<MatchReportResult> reportResult(
    int matchId, {
    int? winnerId,
    bool isDraw = false,
  }) async {
    final response = await ApiHttpClient.send(
      () => http.post(
        Uri.parse('$_baseUrl/matches/$matchId/report'),
        headers: _headers,
        body: jsonEncode({
          'winner_id': isDraw ? null : winnerId,
          'is_draw': isDraw,
        }),
      ),
    );
    final data = ApiHttpClient.parseResponse(
      response,
      200,
      'Could not confirm match result.',
    );
    final raw = data['match'];
    return MatchReportResult(
      matchStatus: (data['match_status'] ?? '').toString(),
      match: raw is Map ? ActiveMatch.fromJson(Map<String, dynamic>.from(raw)) : null,
    );
  }

  static Future<void> rateOpponents(
    int matchId,
    List<Map<String, dynamic>> ratings,
  ) async {
    final response = await ApiHttpClient.send(
      () => http.post(
        Uri.parse('$_baseUrl/matches/$matchId/rate'),
        headers: _headers,
        body: jsonEncode({'ratings': ratings}),
      ),
    );
    ApiHttpClient.parseResponse(response, 200, 'Could not submit ratings.');
  }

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
