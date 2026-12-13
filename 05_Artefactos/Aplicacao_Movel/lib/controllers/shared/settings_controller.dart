// Definições do jogador (notificações, privacidade, unidades). Lê e grava as
// preferências localmente (SharedPreferences) através do SettingsService.
import 'package:flutter/material.dart';
import '../../models/shared/app_settings_model.dart';
import '../../services/shared/settings_service.dart';

class SettingsController extends ChangeNotifier {
  AppSettingsModel settings = const AppSettingsModel();
  bool isLoading = true;

  Future<void> load() async {
    settings = await SettingsService.load();
    isLoading = false;
    notifyListeners();
  }

  Future<void> _update(String key, bool value, AppSettingsModel next) async {
    settings = next;
    notifyListeners();
    await SettingsService.saveBool(key, value);
  }

  Future<void> setPushEnabled(bool v) =>
      _update(SettingsService.kPushEnabled, v, settings.copyWith(pushEnabled: v));

  Future<void> setMatchAlerts(bool v) =>
      _update(SettingsService.kMatchAlerts, v, settings.copyWith(matchAlerts: v));

  Future<void> setCommunityDms(bool v) =>
      _update(SettingsService.kCommunityDms, v, settings.copyWith(communityDms: v));

  Future<void> setTournamentReminders(bool v) => _update(
        SettingsService.kTournamentReminders,
        v,
        settings.copyWith(tournamentReminders: v),
      );

  Future<void> setConnectionRequests(bool v) => _update(
        SettingsService.kConnectionRequests,
        v,
        settings.copyWith(connectionRequests: v),
      );

  Future<void> setUseKm(bool v) =>
      _update(SettingsService.kUseKm, v, settings.copyWith(useKm: v));

  Future<void> setShowOnlineStatus(bool v) async {
    await _update(
      SettingsService.kOnlineStatus,
      v,
      settings.copyWith(showOnlineStatus: v),
    );
    await SettingsService.syncPlayerVisibility(v);
  }

  Future<void> setShareApproxLocation(bool v) => _update(
        SettingsService.kShareLocation,
        v,
        settings.copyWith(shareApproxLocation: v),
      );

  Future<void> setAllowNonConnDms(bool v) => _update(
        SettingsService.kAllowNonConnDms,
        v,
        settings.copyWith(allowNonConnDms: v),
      );

  Future<void> setShowMatchHistory(bool v) => _update(
        SettingsService.kShowMatchHistory,
        v,
        settings.copyWith(showMatchHistory: v),
      );
}