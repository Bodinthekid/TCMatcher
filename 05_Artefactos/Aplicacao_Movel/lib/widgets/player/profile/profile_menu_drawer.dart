import 'package:flutter/material.dart';
import '../../../screens/shared/login_screen.dart';
import '../../../services/shared/auth_services.dart';
import '../../../theme/app_colors.dart';
import '../../shared/drawer_menu_item.dart';
import '../../shared/shared_widgets.dart';
import 'profile_header_card.dart';

class ProfileMenuDrawer extends StatelessWidget {
  const ProfileMenuDrawer({super.key});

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
    final name = AuthService.currentUserName ?? 'Player';
    final email = AuthService.currentUserEmail ?? '@${name.toLowerCase().replaceAll(' ', '')}';

    return Drawer(
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.horizontal(left: Radius.circular(24))),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Row(
                children: [
                  UserAvatar(
                    imageUrl: ProfileHeaderCard.savedAvatar,
                    size: 48,
                    statusColor: ProfileHeaderCard.savedStatus.color,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(email, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.cardBorder, height: 1),
            const SizedBox(height: 8),
            const DrawerMenuItem(icon: Icons.settings_outlined, label: 'Settings'),
            const DrawerMenuItem(icon: Icons.notifications_none_rounded, label: 'Notifications'),
            const DrawerMenuItem(icon: Icons.lock_outline_rounded, label: 'Privacy & Security'),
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
