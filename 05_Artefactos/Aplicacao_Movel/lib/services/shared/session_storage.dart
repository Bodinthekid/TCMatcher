import 'package:shared_preferences/shared_preferences.dart';

class SessionStorage {
  static const _kToken = 'tcmatcher_jwt_token';
  static const _kUserId = 'tcmatcher_user_id';
  static const _kUserName = 'tcmatcher_user_name';
  static const _kUserEmail = 'tcmatcher_user_email';
  static const _kAccountType = 'tcmatcher_account_type';

  static Future<void> saveSession({
    required String token,
    required int? userId,
    String? userName,
    String? userEmail,
    required String accountType,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);

    if (userId != null) {
      await prefs.setInt(_kUserId, userId);
    } else {
      await prefs.remove(_kUserId);
    }

    if (userName != null && userName.isNotEmpty) {
      await prefs.setString(_kUserName, userName);
    } else {
      await prefs.remove(_kUserName);
    }

    if (userEmail != null && userEmail.isNotEmpty) {
      await prefs.setString(_kUserEmail, userEmail);
    } else {
      await prefs.remove(_kUserEmail);
    }

    await prefs.setString(_kAccountType, accountType);
  }

  // CORRIGIDO: o tipo de retorno estava "Future?>" (invÃ¡lido).
  // O correto Ã© Future<Map<String, dynamic>?>.
  static Future<Map<String, dynamic>?> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kToken);
    final accountType = prefs.getString(_kAccountType);

    if (token == null ||
        token.isEmpty ||
        accountType == null ||
        accountType.isEmpty) {
      return null;
    }

    return {
      'token': token,
      'userId': prefs.getInt(_kUserId),
      'userName': prefs.getString(_kUserName),
      'userEmail': prefs.getString(_kUserEmail),
      'accountType': accountType,
    };
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kUserId);
    await prefs.remove(_kUserName);
    await prefs.remove(_kUserEmail);
    await prefs.remove(_kAccountType);
  }
}
