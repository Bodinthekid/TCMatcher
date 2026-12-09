import 'package:flutter/material.dart';
import '../../../screens/shared/login_screen.dart';
import '../../../services/shared/auth_services.dart';
import '../../../theme/app_colors.dart';
import '../../shared/drawer_menu_item.dart';
import 'store_drawer_header.dart';

class StoreMenuDrawer extends StatelessWidget {
  final String storeName;
  final String avatarUrl;

  const StoreMenuDrawer({super.key, required this.storeName, required this.avatarUrl});

  Future<void> _handleLogout(BuildContext context) async {
    await AuthService.clearSession();
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = AuthService.currentUserEmail ?? '@${storeName.toLowerCase().replaceAll(' ', '')}';
    return Drawer(
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.horizontal(left: Radius.circular(24))),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StoreDrawerHeader(storeName: storeName, email: email, avatarUrl: avatarUrl),
            const Divider(color: AppColors.cardBorder, height: 1),
            const SizedBox(height: 8),
            const DrawerMenuItem(icon: Icons.settings_outlined, label: 'Store Settings'),
            const DrawerMenuItem(icon: Icons.notifications_none_rounded, label: 'Notifications'),
            const DrawerMenuItem(icon: Icons.verified_user_outlined, label: 'Store Verification'),
            const DrawerMenuItem(icon: Icons.help_outline_rounded, label: 'Help & Support'),
            const Spacer(),
            const Divider(color: AppColors.cardBorder, height: 1),
            DrawerMenuItem(
              icon: Icons.logout_rounded,
              label: 'Log Out',
              color: AppColors.errorRed,
              onTap: () => _handleLogout(context),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
