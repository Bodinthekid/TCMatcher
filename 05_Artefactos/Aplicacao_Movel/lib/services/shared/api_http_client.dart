import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

typedef JsonMap = Map<String, dynamic>;

class ApiHttpClient {
  static String get baseUrl =>
      (dotenv.env['API_BASE_URL'] ?? 'http://10.0.2.2:3000/api')
          .replaceAll(RegExp(r'/+$'), '');

  static Map<String, String> authHeaders(String? token) {
    if (token == null || token.isEmpty) {
      throw Exception('Sessão expirada. Inicia sessão novamente.');
    }
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static JsonMap parseResponse(
    http.Response response,
    int expectedStatus,
    String defaultError,
  ) {
    dynamic data;
    try {
      data = jsonDecode(response.body);
    } on FormatException {
      throw Exception('Resposta inválida do servidor (HTTP ${response.statusCode}).');
    }

    if (response.statusCode != expectedStatus) {
      final message = data is Map ? data['message'] : null;
      throw Exception(message is String && message.isNotEmpty ? message : defaultError);
    }

    if (data is! Map<String, dynamic>) {
      throw Exception('Formato de resposta inesperado do servidor.');
    }
    return data;
  }

  static Future<http.Response> send(
    Future<http.Response> Function() request, {
    Duration timeout = const Duration(seconds: 15),
    String timeoutMessage = 'O pedido demorou demasiado tempo (Timeout).',
  }) async {
    try {
      return await request().timeout(timeout);
    } on SocketException {
      throw Exception('Sem ligação ao servidor. Verifica a tua rede Wi-Fi e o IP da API.');
    } on TimeoutException {
      throw Exception(timeoutMessage);
    } on http.ClientException catch (e) {
      throw Exception('Erro de comunicação com o servidor: ${e.message}');
    }
  }
}
