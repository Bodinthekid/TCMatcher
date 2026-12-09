import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../../models/player/connection_models.dart';
import '../shared/auth_services.dart';

/// Camada de acesso HTTP para os endpoints de conexões (`/api/connections/...`).
class ConnectionService {
  // Lê a URL base da API a partir do `.env` e remove barras finais extra.
  static String get _baseUrl {
    final raw = dotenv.env['API_BASE_URL'] ?? 'http://10.0.2.2:3000/api';
    return raw.replaceAll(RegExp(r'/+$'), '');
  }

  // Monta os cabeçalhos autenticados com o JWT do utilizador atual.
  static Map<String, String> _headers() {
    final token = AuthService.currentToken;
    if (token == null || token.isEmpty) {
      throw Exception('Session expired. Please log in again.');
    }
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  /// Busca o total de conexões, a lista de jogadores conectados e o estado
  /// da relação entre o utilizador autenticado e `userId`.
  static Future<UserConnectionsSummary> getUserConnections(int userId) async {
    final response = await http
        .get(
          Uri.parse('$_baseUrl/connections/user/$userId'),
          headers: _headers(),
        )
        .timeout(const Duration(seconds: 12));

    final data = _decodeMap(response, 'Failed to load connections.');
    if (response.statusCode != 200) {
      throw Exception(data['message'] ?? 'Failed to load connections.');
    }

    final list = (data['connections'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(ConnectedPlayerItem.fromJson)
        .toList();

    return UserConnectionsSummary(
      connectionsCount:
          int.tryParse(data['connections_count']?.toString() ?? '') ??
              list.length,
      relationStatus: ConnectionRelationStatus.fromApi(
        data['relation_status']?.toString(),
      ),
      relationConnectionId:
          int.tryParse(data['relation_connection_id']?.toString() ?? ''),
      connections: list,
    );
  }

  /// Busca os pedidos de conexão recebidos que ainda aguardam resposta.
  static Future<List<PendingConnectionRequestItem>>
      getMyPendingRequests() async {
    final response = await http
        .get(
          Uri.parse('$_baseUrl/connections/me/pending'),
          headers: _headers(),
        )
        .timeout(const Duration(seconds: 12));

    final data = _decodeMap(response, 'Failed to load pending requests.');
    if (response.statusCode != 200) {
      throw Exception(data['message'] ?? 'Failed to load pending requests.');
    }

    return (data['requests'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(PendingConnectionRequestItem.fromJson)
        .toList();
  }

  /// Envia um pedido de conexão para `targetUserId` (ou aceita automaticamente
  /// se o outro utilizador já tiver enviado um pedido pendente).
  static Future<Map<String, dynamic>> sendConnectionRequest(
    int targetUserId,
  ) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/connections/request/$targetUserId'),
          headers: _headers(),
        )
        .timeout(const Duration(seconds: 12));

    final data = _decodeMap(response, 'Failed to send connection request.');
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(data['message'] ?? 'Failed to send connection request.');
    }
    return data;
  }

  /// Aceita (`accept: true`) ou recusa (`accept: false`) um pedido pendente.
  static Future<void> respondRequest(
    int connectionId, {
    required bool accept,
  }) async {
    final response = await http
        .patch(
          Uri.parse('$_baseUrl/connections/$connectionId/respond'),
          headers: _headers(),
          body: jsonEncode({'action': accept ? 'ACCEPT' : 'DECLINE'}),
        )
        .timeout(const Duration(seconds: 12));

    final data = _decodeMap(response, 'Failed to respond to request.');
    if (response.statusCode != 200) {
      throw Exception(data['message'] ?? 'Failed to respond to request.');
    }
  }

  /// Remove uma conexão existente ou cancela um pedido pendente com `targetUserId`.
  static Future<void> removeConnection(int targetUserId) async {
    final response = await http
        .delete(
          Uri.parse('$_baseUrl/connections/$targetUserId'),
          headers: _headers(),
        )
        .timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) {
      final data = _decodeMap(response, 'Failed to remove connection.');
      throw Exception(data['message'] ?? 'Failed to remove connection.');
    }
  }

  // Garante que o corpo da resposta é um JSON válido no formato de mapa.
  static Map<String, dynamic> _decodeMap(
    http.Response response,
    String fallbackError,
  ) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      throw Exception(fallbackError);
    } on FormatException {
      throw Exception('$fallbackError (HTTP ${response.statusCode})');
    }
  }
}