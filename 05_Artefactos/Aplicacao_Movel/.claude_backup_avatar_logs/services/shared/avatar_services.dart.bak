import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../../utils/avatar_picker_helper.dart';
import 'api_http_client.dart';
import 'auth_services.dart';

class AvatarService {
  static String get apiBaseUrl => ApiHttpClient.baseUrl;

  static String get serverBaseUrl => apiBaseUrl.endsWith('/api')
      ? apiBaseUrl.substring(0, apiBaseUrl.length - 4)
      : apiBaseUrl;

  static String? resolveAvatarUrl(String? avatarUrl) {
    if (avatarUrl == null || avatarUrl.trim().isEmpty) return null;
    final trimmed = avatarUrl.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return trimmed.startsWith('/')
        ? '$serverBaseUrl$trimmed'
        : '$serverBaseUrl/$trimmed';
  }

  static Future<File?> pickImageFromGallery() =>
      AvatarPickerHelper.pickImageFromGallery();

  static Future<File?> pickAndCropAvatar() =>
      AvatarPickerHelper.pickAndCropAvatar();

  static Future<String> uploadAvatar(File imageFile) async {
    final token = AuthService.currentToken;
    if (token == null || token.isEmpty) {
      throw Exception('Sessão expirada. Faz login novamente.');
    }

    final uri = Uri.parse('$apiBaseUrl/users/me/avatar');
    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(await http.MultipartFile.fromPath('avatar', imageFile.path));

    final streamed = await request.send().timeout(const Duration(seconds: 20));
    final response = await http.Response.fromStream(streamed);

    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {}

    if (response.statusCode != 200) {
      throw Exception(data['message'] ?? 'Falha ao enviar a foto de perfil.');
    }

    final savedUrl = data['avatar_url']?.toString();
    if (savedUrl == null || savedUrl.isEmpty) {
      throw Exception('O servidor não devolveu o avatar_url.');
    }
    return savedUrl;
  }
}
