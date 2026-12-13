// Mantém a sessão em memória e no telemóvel (SessionStorage): guardar, restaurar
// ao abrir a app e limpar no logout.
import '../../utils/jwt_token_helper.dart';
import 'session_storage.dart';

class AuthSessionManager {
  static int? currentUserId;
  static String? currentUserName;
  static String? currentUserEmail;
  static String? currentAccountType;
  static String? currentToken;

  static Future<void> applyLogin(Map<String, dynamic> user, String token) async {
    final rawId = user['id'];
    currentUserId = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
    currentUserName = user['name']?.toString();
    currentUserEmail = user['email']?.toString();
    currentAccountType = user['account_type']?.toString();
    currentToken = token;

    await SessionStorage.saveSession(
      token: token,
      userId: currentUserId,
      userName: currentUserName,
      userEmail: currentUserEmail,
      accountType: currentAccountType ?? '',
    );
  }

  static Future<bool> restore() async {
    final saved = await SessionStorage.loadSession();
    final token = saved?['token'] as String?;
    if (token == null || token.isEmpty || JwtTokenHelper.isExpired(token)) {
      await clear();
      return false;
    }
    currentToken = token;
    currentUserId = saved!['userId'] as int?;
    currentUserName = saved['userName'] as String?;
    currentUserEmail = saved['userEmail'] as String?;
    currentAccountType = saved['accountType'] as String?;
    return true;
  }

  static Future<void> clear() async {
    currentUserId = null;
    currentUserName = null;
    currentUserEmail = null;
    currentAccountType = null;
    currentToken = null;
    await SessionStorage.clearSession();
  }
}
