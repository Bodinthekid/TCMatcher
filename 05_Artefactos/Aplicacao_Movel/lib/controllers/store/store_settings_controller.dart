// Definições da conta de loja (notificações, visibilidade no mapa, comunidade).
// Guardadas localmente através do StoreSettingsService.
import 'package:flutter/material.dart';
import '../../models/store/store_settings_model.dart';
import '../../services/store/store_settings_service.dart';

class StoreSettingsController extends ChangeNotifier {
  StoreSettingsModel settings = const StoreSettingsModel();
  bool isLoading = true;

  Future<void> load() async {
    settings = await StoreSettingsService.load();
    isLoading = false;
    notifyListeners();
  }

  Future<void> _update(String key, bool value, StoreSettingsModel next) async {
    settings = next;
    notifyListeners();
    await StoreSettingsService.saveBool(key, value);
  }

  Future<void> setPushEnabled(bool v) =>
      _update(StoreSettingsService.kPushEnabled, v, settings.copyWith(pushEnabled: v));

  Future<void> setTournamentSignups(bool v) => _update(
        StoreSettingsService.kTournamentSignups,
        v,
        settings.copyWith(tournamentSignups: v),
      );

  Future<void> setCommunityMessages(bool v) => _update(
        StoreSettingsService.kCommunityMessages,
        v,
        settings.copyWith(communityMessages: v),
      );

  Future<void> setNewReviews(bool v) =>
      _update(StoreSettingsService.kNewReviews, v, settings.copyWith(newReviews: v));

  Future<void> setEventReminders(bool v) =>
      _update(StoreSettingsService.kEventReminders, v, settings.copyWith(eventReminders: v));

  Future<void> setShowOnDiscoverMap(bool v) =>
      _update(StoreSettingsService.kShowOnMap, v, settings.copyWith(showOnDiscoverMap: v));

  Future<void> setOpenCommunityJoins(bool v) => _update(
        StoreSettingsService.kOpenCommunity,
        v,
        settings.copyWith(openCommunityJoins: v),
      );

  Future<void> setShowTableAvailability(bool v) => _update(
        StoreSettingsService.kShowTables,
        v,
        settings.copyWith(showTableAvailability: v),
      );
}