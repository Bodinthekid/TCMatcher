import 'dart:io';
import 'package:flutter/material.dart';
import '../../models/store/store_profile_data.dart';
import '../../services/player/nearby_player_service.dart';
import '../../services/shared/avatar_services.dart';
import '../../services/store/store_service.dart';
import '../../utils/avatar_picker_helper.dart';

class EditStoreProfileController extends ChangeNotifier {
  final TextEditingController nameController;
  final TextEditingController usernameController;
  final TextEditingController bioController;
  final TextEditingController addressController;
  final TextEditingController hoursController;
  final TextEditingController phoneController;
  final TextEditingController websiteController;
  final TextEditingController tablesController;

  /// URL a mostrar (pode ser um ficheiro local acabado de escolher).
  String avatarUrl;
  String bannerUrl;
  double? latitude;
  double? longitude;
  bool locationChanged = false;
  bool isLocating = false;
  bool isSaving = false;

  EditStoreProfileController(StoreProfileData store)
      : nameController = TextEditingController(text: store.name),
        usernameController = TextEditingController(text: store.username.replaceFirst('@', '')),
        bioController = TextEditingController(text: store.bio),
        addressController = TextEditingController(text: store.address),
        hoursController = TextEditingController(text: store.openingHours),
        phoneController = TextEditingController(text: store.phone),
        websiteController = TextEditingController(text: store.website),
        tablesController = TextEditingController(
          text: store.tablesCount > 0 ? store.tablesCount.toString() : '',
        ),
        avatarUrl = store.avatarUrl,
        bannerUrl = store.bannerUrl,
        latitude = store.latitude,
        longitude = store.longitude;

  bool get hasLocation => latitude != null && longitude != null;

  void setAvatarUrl(String url) {
    avatarUrl = url;
    notifyListeners();
  }

  void setBannerUrl(String url) {
    bannerUrl = url;
    notifyListeners();
  }

  Future<void> pickAvatarFromGallery() async {
    final file = await AvatarPickerHelper.pickAndCropAvatar();
    if (file != null) setAvatarUrl(file.path);
  }

  Future<void> pickBannerFromGallery() async {
    final file = await AvatarPickerHelper.pickAndCropBanner();
    if (file != null) setBannerUrl(file.path);
  }

  /// Usa a localização atual do telemóvel como localização da loja.
  Future<String?> useCurrentLocation() async {
    isLocating = true;
    notifyListeners();
    try {
      final pos = await NearbyPlayerService.getCurrentPosition();
      latitude = pos.latitude;
      longitude = pos.longitude;
      locationChanged = true;
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLocating = false;
      notifyListeners();
    }
  }

  static bool _isLocalFile(String url) {
    final u = url.trim();
    return u.isNotEmpty && !u.startsWith('http://') && !u.startsWith('https://') && File(u).existsSync();
  }

  /// Valida, envia as imagens novas e guarda no servidor.
  /// Devolve o perfil atualizado ou lança uma exceção com a mensagem a mostrar.
  Future<StoreProfileData> save() async {
    final name = nameController.text.trim();
    final username = usernameController.text.trim().replaceAll(' ', '').replaceFirst('@', '');
    final address = addressController.text.trim();
    if (name.length < 2) throw Exception('Store name must have at least 2 characters.');
    if (username.length < 3) throw Exception('Handle must have at least 3 characters.');
    if (address.length < 3) throw Exception('Please add the store address.');
    final tablesText = tablesController.text.trim();
    final tables = tablesText.isEmpty ? 0 : int.tryParse(tablesText);
    if (tables == null || tables < 0 || tables > 500) {
      throw Exception('Tables must be a number between 0 and 500.');
    }

    isSaving = true;
    notifyListeners();
    try {
      String avatar = avatarUrl;
      if (_isLocalFile(avatar)) avatar = await AvatarService.uploadAvatar(File(avatar));
      String banner = bannerUrl;
      if (_isLocalFile(banner)) banner = await StoreService.uploadBanner(File(banner));

      return await StoreService.updateMyStore({
        'store_name': name,
        'username': username.toLowerCase(),
        'address': address,
        'bio': bioController.text.trim(),
        'opening_hours': hoursController.text.trim(),
        'phone': phoneController.text.trim(),
        'website': websiteController.text.trim(),
        'tables_count': tables,
        'avatar_url': avatar,
        'banner_url': banner,
        if (locationChanged && hasLocation) ...{'latitude': latitude, 'longitude': longitude},
      });
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    usernameController.dispose();
    bioController.dispose();
    addressController.dispose();
    hoursController.dispose();
    phoneController.dispose();
    websiteController.dispose();
    tablesController.dispose();
    super.dispose();
  }
}
