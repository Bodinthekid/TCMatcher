// Pedidos HTTP dos torneios (/api/tournaments): listar, criar, editar, inscrever,
// terminar e apagar.
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'api_http_client.dart';
import 'auth_services.dart';

class TournamentService {
  static String get baseUrl => ApiHttpClient.baseUrl;

  static Map<String, String> _headers() {
    final token = AuthService.currentToken;
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static Future<dynamic> postTournament(Map<String, dynamic> bodyData) async {
    return post('/tournaments', bodyData);
  }

  static Future<List<dynamic>> fetchTournaments() async {
    try {
      final response = await ApiHttpClient.send(
        () => http.get(
          Uri.parse('$baseUrl/tournaments'),
          headers: _headers(),
        ),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return data['tournaments'] is List ? data['tournaments'] : [];
      }
      return [];
    } catch (e) {
      debugPrint('Network error: $e');
      return [];
    }
  }

  static Future<dynamic> get(String endpoint) async {
    try {
      final response = await ApiHttpClient.send(
        () => http.get(
          Uri.parse('$baseUrl$endpoint'),
          headers: _headers(),
        ),
      );
      return jsonDecode(response.body);
    } catch (e) {
      debugPrint('Network error: $e');
      return null;
    }
  }

  static Future<dynamic> post(
    String endpoint,
    Map<String, dynamic> bodyData,
  ) async {
    try {
      final response = await ApiHttpClient.send(
        () => http.post(
          Uri.parse('$baseUrl$endpoint'),
          headers: _headers(),
          body: jsonEncode(bodyData),
        ),
      );
      return jsonDecode(response.body);
    } catch (e) {
      debugPrint('Network error: $e');
      return null;
    }
  }

  static Future<dynamic> put(
    String endpoint,
    Map<String, dynamic> bodyData,
  ) async {
    try {
      final response = await ApiHttpClient.send(
        () => http.put(
          Uri.parse('$baseUrl$endpoint'),
          headers: _headers(),
          body: jsonEncode(bodyData),
        ),
      );
      return jsonDecode(response.body);
    } catch (e) {
      debugPrint('Network error: $e');
      return null;
    }
  }

  static Future<dynamic> delete(String endpoint) async {
    try {
      final response = await ApiHttpClient.send(
        () => http.delete(
          Uri.parse('$baseUrl$endpoint'),
          headers: _headers(),
        ),
      );
      return jsonDecode(response.body);
    } catch (e) {
      debugPrint('Network error: $e');
      return null;
    }
  }
}
