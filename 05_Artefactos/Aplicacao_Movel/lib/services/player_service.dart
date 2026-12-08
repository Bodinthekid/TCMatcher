import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'auth_services.dart';

/// Serviço responsável pela comunicação HTTP do perfil do jogador
/// com os endpoints protegidos `/api/players/me/profile`.
class PlayerService {
  /// Reutiliza o URL base já normalizado no `AuthService` (sem barra final).
  static String get baseUrl => AuthService.baseUrl;

  /// Constrói os cabeçalhos HTTP autenticados com o token JWT da sessão atual.
  /// Lança exceção caso não exista token válido em memória.
  static Map<String, String> _authHeaders() {
    final token = AuthService.currentToken;
    if (token == null || token.isEmpty) {
      throw Exception('Sessão expirada. Inicia sessão novamente.');
    }

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  /// Faz o parsing seguro do corpo JSON da resposta HTTP e valida o status esperado.
  /// Extrai a mensagem de erro devolvida pelo backend caso ocorra falha.
  static Map<String, dynamic> _parseResponse(
    http.Response response,
    int expectedStatus,
    String defaultError,
  ) {
    dynamic data;
    try {
      data = jsonDecode(response.body);
    } on FormatException {
      throw Exception(
        'Resposta inválida do servidor (HTTP ${response.statusCode}).',
      );
    }

    if (response.statusCode != expectedStatus) {
      final message = data is Map ? data['message'] : null;
      throw Exception(
        message is String && message.isNotEmpty ? message : defaultError,
      );
    }

    if (data is! Map<String, dynamic>) {
      throw Exception('Formato de resposta inesperado do servidor.');
    }

    return data;
  }

  /// Obtém o perfil completo do jogador autenticado (`GET /api/players/me/profile`).
  /// Devolve o mapa `profile` com dados de `users`, `player_profiles` e `favorite_games`.
  static Future<Map<String, dynamic>> getMyProfile() async {
    final uri = Uri.parse('$baseUrl/players/me/profile');

    try {
      final response = await http
          .get(uri, headers: _authHeaders())
          .timeout(const Duration(seconds: 15));

      final data = _parseResponse(
        response,
        200,
        'Erro ao carregar o perfil do jogador.',
      );

      final profile = data['profile'];
      if (profile is Map<String, dynamic>) {
        return profile;
      }

      return data;
    } on SocketException {
      throw Exception(
        'Sem ligação ao servidor. Verifica a tua rede Wi-Fi e o IP da API.',
      );
    } on TimeoutException {
      throw Exception(
        'O pedido demorou demasiado tempo (Timeout) ao carregar o perfil.',
      );
    } on http.ClientException catch (e) {
      throw Exception('Erro de comunicação com o servidor: ${e.message}');
    }
  }

  /// Atualiza os dados editáveis do perfil do jogador (`PUT /api/players/me/profile`).
  /// Envia apenas os campos não nulos para permitir atualizações parciais
  /// e devolve o perfil atualizado retornado pelo backend.
  static Future<Map<String, dynamic>> updateMyProfile({
    String? name,
    String? username,
    String? avatarUrl,
    String? bio,
    int? experienceLevelId,
    bool? isVisible,
    double? visibilityRadiusKm,
    List<int>? favoriteGameIds,
  }) async {
    final uri = Uri.parse('$baseUrl/players/me/profile');

    // Monta dinamicamente o payload apenas com os campos fornecidos
    final Map<String, dynamic> payload = {};
    if (name != null) payload['name'] = name;
    if (username != null) payload['username'] = username;
    if (avatarUrl != null) payload['avatar_url'] = avatarUrl;
    if (bio != null) payload['bio'] = bio;
    if (experienceLevelId != null) {
      payload['experience_level_id'] = experienceLevelId;
    }
    if (isVisible != null) payload['is_visible'] = isVisible;
    if (visibilityRadiusKm != null) {
      payload['visibility_radius_km'] = visibilityRadiusKm;
    }
    if (favoriteGameIds != null) {
      payload['favorite_game_ids'] = favoriteGameIds;
    }

    try {
      // DEBUG (remover depois de resolver): o que a app envia
      debugPrint('[PlayerService] PUT $uri payload=${jsonEncode(payload)}');

      final response = await http
          .put(
            uri,
            headers: _authHeaders(),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));

      // DEBUG (remover depois de resolver): o que o backend responde
      debugPrint(
        '[PlayerService] -> ${response.statusCode}: ${response.body}',
      );

      final data = _parseResponse(
        response,
        200,
        'Erro ao atualizar o perfil do jogador.',
      );

      final profile = data['profile'];
      if (profile is Map<String, dynamic>) {
        return profile;
      }

      return data;
    } on SocketException {
      throw Exception(
        'Sem ligação ao servidor. Verifica a tua rede Wi-Fi e o IP da API.',
      );
    } on TimeoutException {
      throw Exception(
        'O pedido demorou demasiado tempo (Timeout) ao guardar o perfil.',
      );
    } on http.ClientException catch (e) {
      throw Exception('Erro de comunicação com o servidor: ${e.message}');
    }
  }
}
