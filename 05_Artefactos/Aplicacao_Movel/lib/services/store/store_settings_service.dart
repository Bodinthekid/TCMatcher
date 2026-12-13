// Lê e grava as definições da conta de loja no telemóvel (SharedPreferences).
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/store/store_settings_model.dart';

class StoreSettingsService {
  static const kPushEnabled = 'store_notif_push';
  static const kTournamentSignups = 'store_notif_signups';
  static const kCommunityMessages = 'store_notif_community';
  static const kNewReviews = 'store_notif_reviews';
  static const kEventReminders = 'store_notif_events';
  static const kShowOnMap = 'store_privacy_map';
  static const kOpenCommunity = 'store_privacy_open_community';
  static const kShowTables = 'store_pref_show_tables';

  static Future<StoreSettingsModel> load() async {
    final p = await SharedPreferences.getInstance();
    return StoreSettingsModel(
      pushEnabled: p.getBool(kPushEnabled) ?? true,
      tournamentSignups: p.getBool(kTournamentSignups) ?? true,
      communityMessages: p.getBool(kCommunityMessages) ?? true,
      newReviews: p.getBool(kNewReviews) ?? true,
      eventReminders: p.getBool(kEventReminders) ?? true,
      showOnDiscoverMap: p.getBool(kShowOnMap) ?? true,
      openCommunityJoins: p.getBool(kOpenCommunity) ?? true,
      showTableAvailability: p.getBool(kShowTables) ?? true,
    );
  }

  static Future<void> saveBool(String key, bool value) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(key, value);
  }
}