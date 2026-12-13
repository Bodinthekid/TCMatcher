// Menu lateral da loja (definições, ajuda, terminar sessão).
import 'dart:io';
import 'package:flutter/material.dart';
import '../../../controllers/shared/auth_controller.dart';
import '../../../screens/shared/login_screen.dart';
import '../../../screens/store/store_help_support_screen.dart';
import '../../../screens/store/store_privacy_security_screen.dart';
import '../../../screens/store/store_settings_screen.dart';
import '../../../services/shared/auth_services.dart';
import '../../../theme/app_colors.dart';

class StoreMenuDrawer extends StatelessWidget {
  final String storeName;
  final String avatarUrl;

  const StoreMenuDrawer({
    super.key,
    required this.storeName,
    required this.avatarUrl,
  });

  void _open(BuildContext context, Widget screen) {
    Navigator.pop(context);
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  Future<void> _logout(BuildContext context) async {
    Navigator.pop(context);
    await AuthController.performFullLogout();
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  ImageProvider? _resolveAvatarProvider() {
    final clean = avatarUrl.trim();
    if (clean.isEmpty) return null;
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return NetworkImage(clean);
    }
    final file = File(clean);
    if (file.existsSync()) return FileImage(file);
    return null;
  }

  Widget _item(IconData icon, String label, VoidCallback onTap, {Color color = Colors.white}) {
    return ListTile(
      leading: Icon(icon, color: color == Colors.white ? AppColors.accentCyan : color),
      title: Text(label, style: TextStyle(color: color, fontSize: 14.5, fontWeight: FontWeight.w600)),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = AuthService.currentUserEmail ?? '';
    final avatarProvider = _resolveAvatarProvider();

    return Drawer(
      backgroundColor: AppColors.surface,
      child: SafeArea(
        child: Column(
          children: [
            ListTile(
              contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              leading: CircleAvatar(
                backgroundColor: AppColors.primaryPurpleDark,
                backgroundImage: avatarProvider,
                child: avatarProvider != null
                    ? null
                    : const Icon(Icons.storefront_rounded, color: AppColors.accentCyan),
              ),
              title: Text(storeName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              subtitle: email.isEmpty
                  ? null
                  : Text(email, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ),
            const Divider(color: AppColors.cardBorder, height: 1),
            _item(Icons.settings_outlined, 'Settings', () => _open(context, const StoreSettingsScreen())),
            _item(Icons.shield_outlined, 'Privacy & Security', () => _open(context, const StorePrivacySecurityScreen())),
            _item(Icons.help_outline_rounded, 'Help & Support', () => _open(context, const StoreHelpSupportScreen())),
            const Spacer(),
            const Divider(color: AppColors.cardBorder, height: 1),
            _item(Icons.logout_rounded, 'Log Out', () => _logout(context), color: AppColors.errorRed),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
