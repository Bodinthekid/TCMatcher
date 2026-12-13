// Folha para escolher o banner da loja.
import 'package:flutter/material.dart';
import '../../player/profile/profile_avatar_sheet.dart';

void showStoreBannerSheet({
  required BuildContext context,
  required String currentUrl,
  required ValueChanged<String> onSelect,
}) {
  showProfileAvatarSheet(
    context: context,
    currentUrl: currentUrl,
    onSelect: onSelect,
    title: 'Banner',
    gallerySubtitle: 'Upload an image from your device for your banner',
    removeTitle: 'Remove banner',
    removeSubtitle: 'Revert to the default banner',
  );
}