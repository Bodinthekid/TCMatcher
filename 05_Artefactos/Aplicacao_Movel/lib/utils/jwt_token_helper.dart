// Lê a data de expiração de um token JWT (sem o validar) para saber se a sessão
// guardada ainda serve.
import 'dart:convert';

class JwtTokenHelper {
  static bool isExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return true;

      final normalized = base64Url.normalize(parts[1]);
      final payloadJson = utf8.decode(base64Url.decode(normalized));
      final payload = jsonDecode(payloadJson);

      if (payload is! Map || payload['exp'] == null) return false;

      final expSeconds = payload['exp'] is int
          ? payload['exp'] as int
          : int.tryParse(payload['exp'].toString());
      if (expSeconds == null) return true;

      final nowSeconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      return nowSeconds >= (expSeconds - 10);
    } catch (_) {
      return true;
    }
  }
}
