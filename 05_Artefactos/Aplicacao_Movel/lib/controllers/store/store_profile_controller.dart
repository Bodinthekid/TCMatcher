import 'package:flutter/material.dart';
import '../../models/store/edit_store_profile_result.dart';
import '../../models/store/store_profile_data.dart';
import '../../services/shared/auth_services.dart';

class StoreProfileController extends ChangeNotifier {
  static StoreProfileData? _savedStore;
  late StoreProfileData store;
  final bool isOwnStore;

  StoreProfileController({StoreProfileData? initialData, required this.isOwnStore}) {
    if (initialData != null) {
      store = initialData;
    } else if (_savedStore != null) {
      store = _savedStore!;
    } else {
      final loggedName = AuthService.currentUserName;
      final base = StoreProfileData.defaultStore;
      store = (loggedName != null && loggedName.trim().isNotEmpty)
          ? base.copyWith(name: loggedName, username: loggedName.toLowerCase().replaceAll(' ', ''))
          : base;
      _savedStore = store;
    }
  }

  void applyEdit(EditStoreProfileResult result) {
    store = store.copyWith(
      name: result.name, username: result.username, bio: result.bio,
      address: result.address, openingHours: result.openingHours,
      phone: result.phone, avatarUrl: result.avatarUrl, bannerUrl: result.bannerUrl,
    );
    if (isOwnStore) _savedStore = store;
    notifyListeners();
  }
}
