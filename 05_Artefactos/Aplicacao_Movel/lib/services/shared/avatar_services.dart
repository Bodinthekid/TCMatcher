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

  /// Devolve uma URL http(s) válida para o avatar, ou `null` quando não há
  /// imagem utilizável (vazia, "null", `file://`, caminho local, etc.).
  /// Caminhos relativos do backend (ex.: `/uploads/avatars/x.jpg`) são
  /// convertidos para URL completa com a raiz do servidor.
  static String? resolveAvatarUrl(String? avatarUrl) {
    final trimmed = avatarUrl?.trim() ?? '';
    if (trimmed.isEmpty) return null;

    final lower = trimmed.toLowerCase();
    if (lower == 'null' || lower == 'undefined') return null;

    final String candidate;
    final uploadsIndex = trimmed.indexOf('/uploads/');
    if (uploadsIndex >= 0 &&
        (lower.startsWith('http://') || lower.startsWith('https://'))) {
      // Foto deste servidor gravada com um IP antigo: usa sempre o servidor atual.
      candidate = '$serverBaseUrl${trimmed.substring(uploadsIndex)}';
    } else if (lower.startsWith('http://') || lower.startsWith('https://')) {
      candidate = trimmed;
    } else if (lower.contains('://') || lower.startsWith('file:')) {
      // Outro esquema (file://, content://, ...) não serve para NetworkImage.
      return null;
    } else {
      candidate = trimmed.startsWith('/')
          ? '$serverBaseUrl$trimmed'
          : '$serverBaseUrl/$trimmed';
    }

    final uri = Uri.tryParse(candidate);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    return candidate;
  }

  static Future<File?> pickImageFromGallery() =>
      AvatarPickerHelper.pickImageFromGallery();

  static Future<File?> pickAndCropAvatar() =>
      AvatarPickerHelper.pickAndCropAvatar();

  static Future<String> uploadAvatar(File imageFile) async {
    final token = AuthService.currentToken;
    if (token == null || token.isEmpty) {
      throw Exception('Session expired. Please log in again.');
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
      throw Exception(data['message'] ?? 'Failed to upload the profile picture.');
    }

    final savedUrl = data['avatar_url']?.toString();
    if (savedUrl == null || savedUrl.isEmpty) {
      throw Exception('The server did not return the avatar_url.');
    }
    return savedUrl;
  }
}
