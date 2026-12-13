// Cliente HTTP comum a toda a app: URL base da API (API_BASE_URL no .env),
// cabeçalhos com o token JWT, timeout e conversão de erros de rede/servidor em
// mensagens legíveis.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

typedef JsonMap = Map<String, dynamic>;

class ApiHttpClient {
  /// URL que respondeu no arranque (ver [resolveBaseUrl]); null = ainda não testado.
  static String? _resolvedBaseUrl;
  static bool _fallbackTried = false;

  /// URL do .env (API_BASE_URL), sem "/" no fim.
  static String get configuredBaseUrl =>
      (dotenv.env['API_BASE_URL'] ?? 'http://10.0.2.2:3000/api')
          .replaceAll(RegExp(r'/+$'), '');

  static String get baseUrl => _resolvedBaseUrl ?? configuredBaseUrl;

  /// Endereços a experimentar, por ordem: primeiro o do .env (telemóvel físico
  /// na mesma rede Wi-Fi) e, se não responder, o do próprio computador:
  /// localhost no Chrome / desktop / simulador iOS e 10.0.2.2 no emulador Android.
  static List<String> _candidates() {
    final configured = configuredBaseUrl;
    final uri = Uri.tryParse(configured);
    final port = (uri != null && uri.hasPort) ? uri.port : 3000;
    final path = (uri != null && uri.path.isNotEmpty) ? uri.path : '/api';
    final local = <String>[
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) 'http://10.0.2.2:$port$path',
      'http://localhost:$port$path',
    ];
    return [configured, ...local.where((u) => u != configured)];
  }

  /// Escolhe, no arranque da app, o primeiro endereço da API que responde.
  /// Assim não é preciso mudar o .env para correr no computador: o IP do .env
  /// só é preciso para o telemóvel físico.
  static Future<void> resolveBaseUrl({Duration probeTimeout = const Duration(milliseconds: 2500)}) async {
    for (final candidate in _candidates()) {
      final root = candidate.replaceFirst(RegExp(r'/api$'), '');
      try {
        // A rota "/" do servidor responde sempre ("TCMatcher API is up and running!"),
        // por isso serve para testar se este endereço está acessível.
        final response = await http.get(Uri.parse('$root/')).timeout(probeTimeout);
        if (response.statusCode < 500) {
          _resolvedBaseUrl = candidate;
          debugPrint('[API] a usar $candidate');
          return;
        }
      } catch (_) {
        // não respondeu: experimenta o seguinte
      }
    }
    debugPrint('[API] nenhum endereço respondeu; a usar o do .env: $configuredBaseUrl');
  }

  static Map<String, String> authHeaders(String? token) {
    if (token == null || token.isEmpty) {
      throw Exception('Session expired. Please sign in again.');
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
      throw Exception('Invalid server response (HTTP ${response.statusCode}).');
    }

    if (response.statusCode != expectedStatus) {
      final message = data is Map ? data['message'] : null;
      throw Exception(message is String && message.isNotEmpty ? message : defaultError);
    }

    if (data is! Map<String, dynamic>) {
      throw Exception('Unexpected server response format.');
    }
    return data;
  }

  static Future<http.Response> send(
    Future<http.Response> Function() request, {
    Duration timeout = const Duration(seconds: 15),
    String timeoutMessage = 'The request took too long (timeout).',
  }) async {
    try {
      return await request().timeout(timeout);
    } on Object catch (error) {
      // Falha de ligação: experimenta uma vez os outros endereços e repete o pedido.
      final isConnectionError = error is SocketException ||
          error is TimeoutException ||
          error is http.ClientException;
      if (isConnectionError && !_fallbackTried) {
        _fallbackTried = true;
        final before = baseUrl;
        await resolveBaseUrl();
        if (baseUrl != before) return send(request, timeout: timeout, timeoutMessage: timeoutMessage);
      }
      return _rethrowFriendly(error, timeoutMessage);
    }
  }

  /// Volta a lançar o erro, trocando os erros de rede por mensagens legíveis
  /// para o utilizador; qualquer outro erro passa tal como está.
  static Never _rethrowFriendly(Object error, String timeoutMessage) {
    try {
      throw error;
    } on SocketException {
      throw Exception("Can't reach the server. Check your Wi-Fi network and the API IP.");
    } on TimeoutException {
      throw Exception(timeoutMessage);
    } on http.ClientException catch (e) {
      throw Exception('Server communication error: ${e.message}');
    }
  }
}
