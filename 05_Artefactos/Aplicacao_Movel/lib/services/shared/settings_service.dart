// Lê e grava as definições do jogador no telemóvel (SharedPreferences); algumas
// também são enviadas ao servidor (ex.: visibilidade).
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/shared/app_settings_model.dart';
import '../player/player_service.dart';
import 'auth_services.dart';

class SettingsService {
  static const kPushEnabled = 'settings_notif_push';
  static const kMatchAlerts = 'settings_notif_matches';
  static const kCommunityDms = 'settings_notif_community';
  static const kTournamentReminders = 'settings_notif_tournaments';
  static const kConnectionRequests = 'settings_notif_connections';
  static const kUseKm = 'settings_use_km';
  static const kOnlineStatus = 'privacy_online_status';
  static const kShareLocation = 'privacy_share_location';
  static const kAllowNonConnDms = 'privacy_allow_non_conn_dms';
  static const kShowMatchHistory = 'privacy_show_match_history';

  static Future<AppSettingsModel> load() async {
    final p = await SharedPreferences.getInstance();
    return AppSettingsModel(
      pushEnabled: p.getBool(kPushEnabled) ?? true,
      matchAlerts: p.getBool(kMatchAlerts) ?? true,
      communityDms: p.getBool(kCommunityDms) ?? true,
      tournamentReminders: p.getBool(kTournamentReminders) ?? true,
      connectionRequests: p.getBool(kConnectionRequests) ?? true,
      useKm: p.getBool(kUseKm) ?? true,
      showOnlineStatus: p.getBool(kOnlineStatus) ?? true,
      shareApproxLocation: p.getBool(kShareLocation) ?? true,
      allowNonConnDms: p.getBool(kAllowNonConnDms) ?? true,
      showMatchHistory: p.getBool(kShowMatchHistory) ?? true,
    );
  }

  static Future<void> saveBool(String key, bool value) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(key, value);
  }

  static Future<void> syncPlayerVisibility(bool isVisible) async {
    if (AuthService.currentAccountType != 'PLAYER') return;
    try {
      await PlayerService.updateMyProfile(isVisible: isVisible);
    } catch (_) {}
  }
}