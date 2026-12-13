import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'api_http_client.dart';
import 'auth_services.dart';

class CommunityService {
  static String get baseUrl => ApiHttpClient.baseUrl;

  // Cabeçalhos HTTP com o token de sessão do utilizador.
  static Future<Map<String, String>> _authHeaders() async {
    final token = AuthService.currentToken;
    if (token == null || token.isEmpty) {
      throw Exception('Session expired. Please sign in again.');
    }
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static dynamic _tryDecode(String body) {
    if (body.trim().isEmpty) return null;
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  static String _extractErrorMessage(dynamic decoded, int statusCode) {
    if (decoded is Map<String, dynamic>) {
      final msg = decoded['message'] ?? decoded['error'];
      if (msg != null && msg.toString().trim().isNotEmpty) {
        return msg.toString();
      }
    }
    return 'Server communication error (HTTP $statusCode).';
  }

  static List<dynamic> _extractList(dynamic decoded, List<String> keys) {
    if (decoded is List) return decoded;
    if (decoded is Map<String, dynamic>) {
      for (final key in keys) {
        final value = decoded[key];
        if (value is List) return value;
      }
      final data = decoded['data'];
      if (data is List) return data;
      if (data is Map<String, dynamic>) {
        for (final key in keys) {
          final value = data[key];
          if (value is List) return value;
        }
      }
    }
    return const [];
  }

  static Map<String, dynamic> _extractObject(
    dynamic decoded,
    List<String> keys,
  ) {
    if (decoded is Map<String, dynamic>) {
      for (final key in keys) {
        final value = decoded[key];
        if (value is Map<String, dynamic>) return value;
      }
      final data = decoded['data'];
      if (data is Map<String, dynamic>) {
        for (final key in keys) {
          final value = data[key];
          if (value is Map<String, dynamic>) return value;
        }
        return data;
      }
      return decoded;
    }
    return const {};
  }

  // --- COMUNIDADES ---

  static Future<List<dynamic>> fetchCommunities({bool joinedOnly = false}) async {
    final headers = await _authHeaders();
    final uri = joinedOnly
        ? Uri.parse('$baseUrl/communities?joined=true')
        : Uri.parse('$baseUrl/communities');

    final response = await ApiHttpClient.send(() => http.get(uri, headers: headers));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }

    return _extractList(decoded, ['communities', 'items', 'results']);
  }

  static Future<Map<String, dynamic>> createCommunity({
    required String name,
    String? description,
    int? gameId,
    bool isPrivate = false,
  }) async {
    final headers = await _authHeaders();
    final response = await ApiHttpClient.send(() => http.post(
      Uri.parse('$baseUrl/communities'),
      headers: headers,
      body: jsonEncode({
        'name': name.trim(),
        'description': description?.trim(),
        'game_id': gameId,
        'is_private': isPrivate ? 1 : 0,
      }),
    ));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }

    return _extractObject(decoded, ['community', 'item']);
  }

  static Future<Map<String, dynamic>> updateCommunity({
    required int communityId,
    required String name,
    String? description,
    int? gameId,
    bool isPrivate = false,
  }) async {
    final headers = await _authHeaders();
    final response = await ApiHttpClient.send(() => http.put(
      Uri.parse('$baseUrl/communities/$communityId'),
      headers: headers,
      body: jsonEncode({
        'name': name.trim(),
        'description': description?.trim(),
        'game_id': gameId,
        'is_private': isPrivate ? 1 : 0,
      }),
    ));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }

    return _extractObject(decoded, ['community', 'item']);
  }

  static Future<Map<String, dynamic>> joinCommunity(int communityId) async {
    final headers = await _authHeaders();
    final response = await ApiHttpClient.send(() => http.post(
      Uri.parse('$baseUrl/communities/$communityId/join'),
      headers: headers,
    ));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }

    return _extractObject(decoded, ['community', 'membership']);
  }

  static Future<void> leaveCommunity(int communityId) async {
    final headers = await _authHeaders();
    final response = await ApiHttpClient.send(() => http.post(
      Uri.parse('$baseUrl/communities/$communityId/leave'),
      headers: headers,
    ));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }
  }

  static Future<void> deleteCommunity(int communityId) async {
    final headers = await _authHeaders();
    final response = await ApiHttpClient.send(() => http.delete(
      Uri.parse('$baseUrl/communities/$communityId'),
      headers: headers,
    ));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }
  }

  // --- MEMBROS ---

  static Future<List<dynamic>> fetchCommunityMembers(int communityId) async {
    final headers = await _authHeaders();
    final response = await ApiHttpClient.send(() => http.get(
      Uri.parse('$baseUrl/communities/$communityId/members'),
      headers: headers,
    ));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }

    return _extractList(decoded, ['members', 'items', 'results']);
  }

  static Future<void> removeCommunityMember({
    required int communityId,
    required int memberId,
  }) async {
    final headers = await _authHeaders();
    final response = await ApiHttpClient.send(() => http.delete(
      Uri.parse('$baseUrl/communities/$communityId/members/$memberId'),
      headers: headers,
    ));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }
  }

  // --- CANAIS ---

  static Future<List<dynamic>> fetchChannels(int communityId) async {
    final headers = await _authHeaders();
    final response = await ApiHttpClient.send(() => http.get(
      Uri.parse('$baseUrl/communities/$communityId/channels'),
      headers: headers,
    ));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }

    return _extractList(decoded, ['channels', 'items', 'results']);
  }

  static Future<Map<String, dynamic>> createChannel({
    required int communityId,
    required String name,
    String category = 'General',
  }) async {
    final headers = await _authHeaders();
    final response = await ApiHttpClient.send(() => http.post(
      Uri.parse('$baseUrl/communities/$communityId/channels'),
      headers: headers,
      body: jsonEncode({
        'name': name.trim(),
        'category': category.trim().isEmpty ? 'General' : category.trim(),
      }),
    ));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }

    return _extractObject(decoded, ['channel', 'item']);
  }

  static Future<void> deleteChannel({
    required int communityId,
    required int channelId,
  }) async {
    final headers = await _authHeaders();
    final response = await ApiHttpClient.send(() => http.delete(
      Uri.parse('$baseUrl/communities/$communityId/channels/$channelId'),
      headers: headers,
    ));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }
  }

  /// Envia o ícone da comunidade (só o dono). Devolve o icon_url guardado.
  static Future<String> uploadCommunityIcon({
    required int communityId,
    required File file,
  }) async {
    final token = AuthService.currentToken;
    if (token == null || token.isEmpty) {
      throw Exception('Session expired. Please sign in again.');
    }
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/communities/$communityId/icon'),
    )
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(await http.MultipartFile.fromPath('icon', file.path));

    final streamed = await request.send().timeout(const Duration(seconds: 20));
    final response = await http.Response.fromStream(streamed);
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }
    final url = decoded is Map ? decoded['icon_url']?.toString() : null;
    if (url == null || url.isEmpty) {
      throw Exception('The server did not return the community image.');
    }
    return url;
  }

  // --- MENSAGENS DE CANAL ---

  static Future<List<dynamic>> fetchChannelMessages({
    required int communityId,
    required int channelId,
  }) async {
    final headers = await _authHeaders();
    final response = await ApiHttpClient.send(() => http.get(
      Uri.parse(
        '$baseUrl/communities/$communityId/channels/$channelId/messages',
      ),
      headers: headers,
    ));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }

    return _extractList(decoded, ['messages', 'items', 'results']);
  }

  static Future<Map<String, dynamic>> sendChannelMessage({
    required int communityId,
    required int channelId,
    required String content,
  }) async {
    final headers = await _authHeaders();
    final response = await ApiHttpClient.send(() => http.post(
      Uri.parse(
        '$baseUrl/communities/$communityId/channels/$channelId/messages',
      ),
      headers: headers,
      body: jsonEncode({'content': content.trim()}),
    ));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }

    return _extractObject(decoded, ['messageItem', 'message', 'item']);
  }

  // --- MENSAGENS DIRETAS (DMs) ---

  static Future<List<dynamic>> fetchDirectThreads() async {
    final headers = await _authHeaders();
    final response = await ApiHttpClient.send(() => http.get(
      Uri.parse('$baseUrl/messages/dm/threads'),
      headers: headers,
    ));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }

    return _extractList(decoded, ['threads', 'items', 'results']);
  }

  static Future<List<dynamic>> fetchDmContacts() async {
    final headers = await _authHeaders();
    final response = await ApiHttpClient.send(() => http.get(
      Uri.parse('$baseUrl/messages/dm/contacts'),
      headers: headers,
    ));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }

    return _extractList(decoded, ['contacts', 'items', 'results']);
  }

  static Future<List<dynamic>> fetchDirectMessages(int otherUserId) async {
    final headers = await _authHeaders();
    final response = await ApiHttpClient.send(() => http.get(
      Uri.parse('$baseUrl/messages/dm/$otherUserId'),
      headers: headers,
    ));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }

    return _extractList(decoded, ['messages', 'items', 'results']);
  }

  static Future<Map<String, dynamic>> sendDirectMessage({
    required int otherUserId,
    required String content,
  }) async {
    final headers = await _authHeaders();
    final response = await ApiHttpClient.send(() => http.post(
      Uri.parse('$baseUrl/messages/dm/$otherUserId'),
      headers: headers,
      body: jsonEncode({'content': content.trim()}),
    ));
    final decoded = _tryDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(decoded, response.statusCode));
    }

    return _extractObject(decoded, ['messageItem', 'message', 'item']);
  }
}