import 'package:flutter/material.dart';
import '../../models/store/edit_store_profile_result.dart';

class EditStoreProfileController extends ChangeNotifier {
  final TextEditingController nameController;
  final TextEditingController usernameController;
  final TextEditingController bioController;
  final TextEditingController addressController;
  final TextEditingController hoursController;
  final TextEditingController phoneController;
  String avatarUrl;
  String bannerUrl;

  EditStoreProfileController({
    required String initialName,
    required String initialUsername,
    required String initialBio,
    required String initialAddress,
    required String initialOpeningHours,
    required String initialPhone,
    required String initialAvatarUrl,
    required String initialBannerUrl,
  })  : nameController = TextEditingController(text: initialName),
        usernameController = TextEditingController(text: initialUsername.replaceFirst('@', '')),
        bioController = TextEditingController(text: initialBio),
        addressController = TextEditingController(text: initialAddress),
        hoursController = TextEditingController(text: initialOpeningHours),
        phoneController = TextEditingController(text: initialPhone),
        avatarUrl = initialAvatarUrl,
        bannerUrl = initialBannerUrl;

  void setAvatarUrl(String url) {
    avatarUrl = url;
    notifyListeners();
  }

  void setBannerUrl(String url) {
    bannerUrl = url;
    notifyListeners();
  }

  EditStoreProfileResult? buildResult() {
    final name = nameController.text.trim();
    final username = usernameController.text.trim().replaceAll(' ', '').replaceFirst('@', '');
    if (name.isEmpty || username.isEmpty) return null;

    return EditStoreProfileResult(
      name: name, username: username, bio: bioController.text.trim(),
      address: addressController.text.trim(), openingHours: hoursController.text.trim(),
      phone: phoneController.text.trim(), avatarUrl: avatarUrl, bannerUrl: bannerUrl,
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    usernameController.dispose();
    bioController.dispose();
    addressController.dispose();
    hoursController.dispose();
    phoneController.dispose();
    super.dispose();
  }
}
