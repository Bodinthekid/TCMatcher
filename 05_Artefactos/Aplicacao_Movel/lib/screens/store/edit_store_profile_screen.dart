import 'package:flutter/material.dart';
import '../../controllers/store/edit_store_profile_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/profile/profile_avatar_sheet.dart';
import '../../widgets/store/profile/edit_store_app_bar.dart';
import '../../widgets/store/profile/edit_store_fields_section.dart';
import '../../widgets/store/profile/edit_store_media_header.dart';
import '../../widgets/store/profile/store_banner_sheet.dart';

export '../../models/store/edit_store_profile_result.dart';

class EditStoreProfileScreen extends StatefulWidget {
  final String initialName;
  final String initialUsername;
  final String initialBio;
  final String initialAddress;
  final String initialOpeningHours;
  final String initialPhone;
  final String initialAvatarUrl;
  final String initialBannerUrl;

  const EditStoreProfileScreen({
    super.key,
    required this.initialName,
    required this.initialUsername,
    required this.initialBio,
    required this.initialAddress,
    required this.initialOpeningHours,
    required this.initialPhone,
    required this.initialAvatarUrl,
    required this.initialBannerUrl,
  });

  @override
  State<EditStoreProfileScreen> createState() => _EditStoreProfileScreenState();
}

class _EditStoreProfileScreenState extends State<EditStoreProfileScreen> {
  late final _controller = EditStoreProfileController(
    initialName: widget.initialName,
    initialUsername: widget.initialUsername,
    initialBio: widget.initialBio,
    initialAddress: widget.initialAddress,
    initialOpeningHours: widget.initialOpeningHours,
    initialPhone: widget.initialPhone,
    initialAvatarUrl: widget.initialAvatarUrl,
    initialBannerUrl: widget.initialBannerUrl,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final result = _controller.buildResult();
    if (result != null) return Navigator.pop(context, result);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Store name and handle cannot be empty.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: EditStoreAppBar(onClose: () => Navigator.pop(context), onSave: _save),
        body: SingleChildScrollView(
          child: Column(
            children: [
              EditStoreMediaHeader(
                bannerUrl: _controller.bannerUrl,
                avatarUrl: _controller.avatarUrl,
                onEditBanner: () => showStoreBannerSheet(
                  context: context,
                  currentUrl: _controller.bannerUrl,
                  onSelect: (url) => url == '__PICK_GALLERY__'
                      ? _controller.pickBannerFromGallery()
                      : _controller.setBannerUrl(url),
                ),
                onEditAvatar: () => showProfileAvatarSheet(
                  context: context,
                  currentUrl: _controller.avatarUrl,
                  onSelect: (url) => url == '__PICK_GALLERY__'
                      ? _controller.pickAvatarFromGallery()
                      : _controller.setAvatarUrl(url),
                ),
              ),
              EditStoreFieldsSection(
                nameController: _controller.nameController,
                usernameController: _controller.usernameController,
                bioController: _controller.bioController,
                addressController: _controller.addressController,
                hoursController: _controller.hoursController,
                phoneController: _controller.phoneController,
              ),
            ],
          ),
        ),
      ),
    );
  }
}