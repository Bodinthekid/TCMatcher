import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Guarda se o tutorial de boas-vindas já foi visto neste telemóvel.
class TutorialService {
  static const int _version = 1; // subir para voltar a mostrar a todos
  static const String _key = 'tutorial_seen_v$_version';

  static Future<bool> shouldShow() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final seen = prefs.getBool(_key) ?? false;
      debugPrint('[TUTORIAL] already seen: $seen');
      return !seen;
    } catch (e) {
      debugPrint('[TUTORIAL] error reading preferences: $e');
      return false; // se falhar, não bloqueia a entrada no app
    }
  }

  static Future<void> markSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, true);
    } catch (_) {}
  }
}
