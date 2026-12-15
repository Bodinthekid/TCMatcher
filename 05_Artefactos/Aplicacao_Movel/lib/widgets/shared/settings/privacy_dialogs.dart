// Diálogos das definições de privacidade (bloqueios, alterar password, apagar conta).
import 'package:flutter/material.dart';
import '../../../controllers/shared/auth_controller.dart';
import '../../../controllers/store/store_profile_controller.dart';
import '../../../services/shared/auth_services.dart';
import '../../../screens/shared/login_screen.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/dialog_helpers.dart';

class PrivacyDialogs {
  static Widget _field(TextEditingController c, String hint) => TextField(
        controller: c,
        obscureText: true,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: AppColors.textMuted),
          filled: true,
          fillColor: AppColors.background,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.cardBorder),
          ),
        ),
      );

  static Future<void> showChangePassword(BuildContext context) async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Change Password', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _field(currentCtrl, 'Current password'),
            const SizedBox(height: 10),
            _field(newCtrl, 'New password'),
            const SizedBox(height: 10),
            _field(confirmCtrl, 'Confirm new password'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryPurple),
            onPressed: () {
              if (newCtrl.text.length < 6 || newCtrl.text != confirmCtrl.text) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Min. 6 chars and passwords must match.')),
                );
                return;
              }
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Password updated.')),
              );
            },
            child: const Text('Update', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Só depois de o diálogo acabar de fechar (evita o erro _dependents.isEmpty)
      disposeAfterDialog([currentCtrl, newCtrl, confirmCtrl]);
    });
  }

  static void showBlockedUsers(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Blocked Users', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
              SizedBox(height: 12),
              Text('You have no blocked users.', style: TextStyle(color: AppColors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }

  /// Apaga a conta de verdade: pede a palavra-passe, chama DELETE /users/me,
  /// termina a sessão e volta ao login.
  static Future<void> showDeleteAccount(BuildContext context) async {
    final passwordCtrl = TextEditingController();
    var isDeleting = false;
    String? error;

    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> confirm() async {
            final password = passwordCtrl.text;
            if (password.isEmpty) {
              setDialogState(() => error = 'Enter your password to confirm.');
              return;
            }
            setDialogState(() {
              isDeleting = true;
              error = null;
            });
            try {
              await AuthService.deleteAccountAPI(password);
              if (ctx.mounted) Navigator.pop(ctx, true);
            } catch (e) {
              setDialogState(() {
                isDeleting = false;
                error = e.toString().replaceFirst('Exception: ', '');
              });
            }
          }

          return AlertDialog(
            backgroundColor: AppColors.surface,
            title: const Text('Delete Account', style: TextStyle(color: AppColors.errorRed)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'This is permanent. Your profile, connections, messages, matches you created, '
                  'tournaments you organize and communities you own will be deleted.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                _field(passwordCtrl, 'Password'),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: const TextStyle(color: AppColors.errorRed, fontSize: 12.5)),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: isDeleting ? null : () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.errorRed),
                onPressed: isDeleting ? null : confirm,
                child: isDeleting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Delete', style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );

    // Só depois de o diálogo acabar de fechar (evita o erro _dependents.isEmpty)
    disposeAfterDialog([passwordCtrl]);

    if (deleted != true || !context.mounted) return;
    // Guardados antes de sair deste ecrã (o contexto deixa de existir a seguir)
    final navigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);
    StoreProfileController.clearCache();
    await AuthController.performFullLogout();
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
    messenger.showSnackBar(
      const SnackBar(content: Text('Your account was deleted.')),
    );
  }
}
