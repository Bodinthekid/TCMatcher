// Folha para escolher o avatar (galeria ou imagens predefinidas).
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

void showProfileAvatarSheet({
  required BuildContext context,
  required String currentUrl,
  required ValueChanged<String> onSelect,
  String title = 'Profile Picture',
  String gallerySubtitle = 'Upload an image from your device to your profile',
  String removeTitle = 'Remove photo',
  String removeSubtitle = 'Revert to the default profile icon',
}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.accentCyan,
              ),
              title: const Text(
                'Choose from gallery',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                gallerySubtitle,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
              onTap: () {
                Navigator.pop(ctx);
                onSelect('__PICK_GALLERY__');
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline,
                color: AppColors.errorRed,
              ),
              title: Text(
                removeTitle,
                style: const TextStyle(
                  color: AppColors.errorRed,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                removeSubtitle,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
              onTap: () {
                Navigator.pop(ctx);
                onSelect('');
              },
            ),
          ],
        ),
      ),
    ),
  );
}