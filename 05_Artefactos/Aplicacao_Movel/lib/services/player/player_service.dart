// Pedidos HTTP do perfil do jogador: ler o próprio perfil, o de outro jogador e
// gravar alterações (/api/players/...).
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../shared/api_http_client.dart';
import '../shared/auth_services.dart';

class PlayerService {
  static String get baseUrl => AuthService.baseUrl;

  static Future<JsonMap> getMyProfile() async {
    final uri = Uri.parse('$baseUrl/players/me/profile');
    final response = await ApiHttpClient.send(
      () => http.get(
        uri,
        headers: ApiHttpClient.authHeaders(AuthService.currentToken),
      ),
      timeoutMessage: 'Timed out loading the profile.',
    );

    final data = ApiHttpClient.parseResponse(
      response,
      200,
      'Error loading the player profile.',
    );
    final profile = data['profile'];
    return profile is Map<String, dynamic> ? profile : data;
  }

  static Future<JsonMap> getPlayerProfile(int userId) async {
    final uri = Uri.parse('$baseUrl/players/$userId/profile');
    final response = await ApiHttpClient.send(
      () => http.get(
        uri,
        headers: ApiHttpClient.authHeaders(AuthService.currentToken),
      ),
      timeoutMessage: 'Timed out loading the player profile.',
    );

    final data = ApiHttpClient.parseResponse(
      response,
      200,
      'Error loading the player profile.',
    );
    final profile = data['profile'];
    return profile is Map<String, dynamic> ? profile : data;
  }

  static Future<JsonMap> updateMyProfile({
    String? name,
    String? username,
    String? avatarUrl,
    String? bio,
    int? experienceLevelId,
    int? presenceStatusId,
    bool? isVisible,
    double? visibilityRadiusKm,
    List<int>? favoriteGameIds,
  }) async {
    final uri = Uri.parse('$baseUrl/players/me/profile');
    final payload = <String, dynamic>{
      'name': ?name,
      'username': ?username,
      'avatar_url': ?avatarUrl,
      'bio': ?bio,
      'experience_level_id': ?experienceLevelId,
      'presence_status_id': ?presenceStatusId,
      'is_visible': ?isVisible,
      'visibility_radius_km': ?visibilityRadiusKm,
      'favorite_game_ids': ?favoriteGameIds,
    };

    final response = await ApiHttpClient.send(
      () => http.put(
        uri,
        headers: ApiHttpClient.authHeaders(AuthService.currentToken),
        body: jsonEncode(payload),
      ),
      timeoutMessage: 'Timed out saving the profile.',
    );

    final data = ApiHttpClient.parseResponse(
      response,
      200,
      'Error updating the player profile.',
    );
    final profile = data['profile'];
    return profile is Map<String, dynamic> ? profile : data;
  }
}
