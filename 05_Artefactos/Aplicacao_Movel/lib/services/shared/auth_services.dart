// Pedidos HTTP de autenticação (registo de jogador/loja e login) e acesso aos dados
// da sessão atual (token, id, nome, tipo de conta).
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../utils/jwt_token_helper.dart';
import 'api_http_client.dart';
import 'auth_session_manager.dart';

export 'api_http_client.dart' show JsonMap;

class AuthService {
  static int? get currentUserId => AuthSessionManager.currentUserId;
  static set currentUserId(int? v) => AuthSessionManager.currentUserId = v;
  static String? get currentUserName => AuthSessionManager.currentUserName;
  static set currentUserName(String? v) => AuthSessionManager.currentUserName = v;
  static String? get currentUserEmail => AuthSessionManager.currentUserEmail;
  static set currentUserEmail(String? v) => AuthSessionManager.currentUserEmail = v;
  static String? get currentAccountType => AuthSessionManager.currentAccountType;
  static set currentAccountType(String? v) => AuthSessionManager.currentAccountType = v;
  static String? get currentToken => AuthSessionManager.currentToken;
  static set currentToken(String? v) => AuthSessionManager.currentToken = v;

  static String get baseUrl => ApiHttpClient.baseUrl;

  static Future<http.Response> _post(String endpoint, JsonMap body) {
    final url = Uri.parse('$baseUrl/$endpoint');
    return ApiHttpClient.send(
      () => http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ),
      timeout: const Duration(seconds: 10),
    );
  }

  static Future<void> registerPlayerAPI({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _post('users/register', {
      'name': name,
      'email': email,
      'password': password,
      'account_type': 'PLAYER',
    });
    ApiHttpClient.parseResponse(response, 201, 'Error registering player.');
  }

  static Future<void> registerStoreAPI({
    required String storeName,
    required String email,
    required String password,
    required String address,
    String? phone,
    String? openingHours,
  }) async {
    final response = await _post('users/register', {
      'name': storeName,
      'store_name': storeName,
      'email': email,
      'password': password,
      'account_type': 'STORE',
      'address': address,
      'phone': phone,
      'opening_hours': openingHours,
    });
    ApiHttpClient.parseResponse(response, 201, 'Error registering store.');
  }

  static Future<JsonMap> loginAPI({
    required String email,
    required String password,
  }) async {
    final response = await _post('users/login', {
      'email': email,
      'password': password,
    });
    final data = ApiHttpClient.parseResponse(
      response,
      200,
      'Incorrect email or password.',
    );

    final user = data['user'];
    if (user is! Map<String, dynamic>) throw Exception('Invalid user data.');
    final token = data['token'];
    if (token is! String || token.isEmpty) {
      throw Exception('Authentication token not received from the server.');
    }

    await AuthSessionManager.applyLogin(user, token);
    return data;
  }

  static bool isTokenExpired(String token) => JwtTokenHelper.isExpired(token);
  static Future<bool> restoreSession() => AuthSessionManager.restore();
  static Future<void> clearSession() => AuthSessionManager.clear();

  /// Apaga a conta da sessão no servidor (DELETE /users/me, pede a palavra-passe).
  /// Lança uma exceção com a mensagem do servidor se falhar.
  static Future<void> deleteAccountAPI(String password) async {
    final response = await ApiHttpClient.send(
      () => http.delete(
        Uri.parse('$baseUrl/users/me'),
        headers: ApiHttpClient.authHeaders(currentToken),
        body: jsonEncode({'password': password}),
      ),
      timeout: const Duration(seconds: 15),
    );
    ApiHttpClient.parseResponse(response, 200, 'Could not delete the account.');
  }
}
