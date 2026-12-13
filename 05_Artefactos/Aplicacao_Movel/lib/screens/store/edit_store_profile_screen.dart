import 'package:flutter/material.dart';
import '../../controllers/store/edit_store_profile_controller.dart';
import '../../models/store/store_profile_data.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/profile/profile_avatar_sheet.dart';
import '../../widgets/store/profile/edit_store_app_bar.dart';
import '../../widgets/store/profile/edit_store_fields_section.dart';
import '../../widgets/store/profile/edit_store_media_header.dart';
import '../../widgets/store/profile/store_banner_sheet.dart';

/// Edita o perfil da loja e guarda no servidor.
/// Devolve (Navigator.pop) o perfil atualizado.
class EditStoreProfileScreen extends StatefulWidget {
  final StoreProfileData store;

  const EditStoreProfileScreen({super.key, required this.store});

  @override
  State<EditStoreProfileScreen> createState() => _EditStoreProfileScreenState();
}

class _EditStoreProfileScreenState extends State<EditStoreProfileScreen> {
  late final _controller = EditStoreProfileController(widget.store);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _save() async {
    if (_controller.isSaving) return;
    try {
      final updated = await _controller.save();
      if (!mounted) return;
      Navigator.pop(context, updated);
    } catch (e) {
      if (mounted) _snack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _useLocation() async {
    final err = await _controller.useCurrentLocation();
    if (!mounted) return;
    _snack(err ?? 'Location updated. Tap Done to save.');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: EditStoreAppBar(onClose: () => Navigator.pop(context), onSave: _save),
        body: Stack(
          children: [
            SingleChildScrollView(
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
                    websiteController: _controller.websiteController,
                    tablesController: _controller.tablesController,
                    hasLocation: _controller.hasLocation,
                    isLocating: _controller.isLocating,
                    onUseCurrentLocation: _useLocation,
                  ),
                ],
              ),
            ),
            if (_controller.isSaving)
              Positioned.fill(
                child: Container(
                  color: Colors.black45,
                  alignment: Alignment.center,
                  child: const CircularProgressIndicator(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
