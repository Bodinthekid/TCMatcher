import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_colors.dart';
import 'auth_services.dart';

class AvatarService {
  static final ImagePicker _picker = ImagePicker();

  static String get apiBaseUrl {
    final raw = dotenv.env['API_BASE_URL'] ?? 'http://10.0.2.2:3000/api';
    return raw.replaceAll(RegExp(r'/+$'), '');
  }

  /// Base do servidor sem `/api` para resolver caminhos como `/uploads/avatars/...`.
  static String get serverBaseUrl {
    if (apiBaseUrl.endsWith('/api')) {
      return apiBaseUrl.substring(0, apiBaseUrl.length - 4);
    }
    return apiBaseUrl;
  }

  /// Converte `avatarUrl` num URL completo utilizável por `NetworkImage`, ou `null` se vazio.
  static String? resolveAvatarUrl(String? avatarUrl) {
    if (avatarUrl == null || avatarUrl.trim().isEmpty) return null;
    final trimmed = avatarUrl.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      return '$serverBaseUrl$trimmed';
    }
    return '$serverBaseUrl/$trimmed';
  }

  /// Abre a galeria do dispositivo e devolve o `File` escolhido (ou `null` se cancelado).
  static Future<File?> pickImageFromGallery() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (picked == null) return null;
    return File(picked.path);
  }

  /// Abre a galeria, aplica recorte quadrado (`1:1`) e devolve o `File` recortado em `.jpg`
  /// (ou `null` se o utilizador cancelar a escolha ou o corte).
  static Future<File?> pickAndCropAvatar() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
    );
    if (picked == null) return null;

    final cropped = await ImageCropper().cropImage(
      sourcePath: picked.path,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      compressFormat: ImageCompressFormat.jpg,
      compressQuality: 85,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Cortar foto',
          toolbarColor: AppColors.surface,
          toolbarWidgetColor: Colors.white,
          activeControlsWidgetColor: AppColors.accentCyan,
          lockAspectRatio: true,
          initAspectRatio: CropAspectRatioPreset.square,
        ),
        IOSUiSettings(
          title: 'Cortar foto',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
        ),
      ],
    );

    if (cropped == null) return null;
    return File(cropped.path);
  }

  /// Envia o ficheiro via `multipart/form-data` no campo `avatar` para o backend
  /// e devolve o `avatar_url` guardado na base de dados.
  static Future<String> uploadAvatar(File imageFile) async {
    final token = AuthService.currentToken;
    if (token == null || token.isEmpty) {
      throw Exception('Sessão expirada. Faz login novamente.');
    }

    // Confere se a rota no teu backend está em `/users/me/avatar` ou `/players/me/avatar`.
    final uri = Uri.parse('$apiBaseUrl/users/me/avatar');

    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(
        await http.MultipartFile.fromPath('avatar', imageFile.path),
      );

    final streamed =
        await request.send().timeout(const Duration(seconds: 20));
    final response = await http.Response.fromStream(streamed);

    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        data = decoded;
      }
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