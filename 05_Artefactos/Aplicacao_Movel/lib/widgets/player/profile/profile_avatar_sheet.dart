import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

/// Abre o modal para escolher uma foto da galeria ou remover a foto atual.
void showProfileAvatarSheet({
  required BuildContext context,
  required String currentUrl,
  required void Function(String value) onSelect,
}) {
  final hasAvatar = currentUrl.trim().isNotEmpty;

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Foto de perfil',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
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
                  'Escolher da galeria',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'Envia uma imagem do dispositivo para o perfil',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  onSelect('__PICK_GALLERY__');
                },
              ),
              if (hasAvatar)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.redAccent,
                  ),
                  title: const Text(
                    'Remover foto',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Voltar ao Ã­cone de perfil genÃ©rico',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    onSelect('');
                  },
                ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      );
    },
  );
}
