// Barra superior do ecrã de edição de perfil (fechar / guardar).
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class EditProfileAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool isBusy;
  final bool isSaving;
  final VoidCallback onClose;
  final VoidCallback onSave;

  const EditProfileAppBar({
    super.key,
    required this.isBusy,
    required this.isSaving,
    required this.onClose,
    required this.onSave,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      centerTitle: true,
      leading: IconButton(
        icon: const Icon(Icons.close_rounded, color: Colors.white),
        onPressed: isBusy ? null : onClose,
      ),
      title: const Text(
        'Edit profile',
        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700),
      ),
      actions: [
        TextButton(
          onPressed: isBusy ? null : onSave,
          child: isSaving
              ? const SizedBox(
                  width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accentCyan),
                )
              : const Text(
                  'Done',
                  style: TextStyle(color: AppColors.accentCyan, fontSize: 15, fontWeight: FontWeight.w700),
                ),
        ),
      ],
    );
  }
}
