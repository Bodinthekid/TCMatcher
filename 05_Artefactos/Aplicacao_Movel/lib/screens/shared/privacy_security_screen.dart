// Privacidade e segurança do jogador (localização aproximada, bloqueios, conta).
import 'package:flutter/material.dart';
import '../../controllers/shared/settings_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shared/settings/privacy_dialogs.dart';
import '../../widgets/shared/settings/settings_nav_tile.dart';
import '../../widgets/shared/settings/settings_section_card.dart';
import '../../widgets/shared/settings/settings_switch_tile.dart';

class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key});

  @override
  State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  final _controller = SettingsController();

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) {
        final s = _controller.settings;
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            title: const Text('Privacy & Security', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              const SettingsSectionTitle('Privacy'),
              SettingsCard(
                children: [
                  SettingsSwitchTile(
                    icon: Icons.visibility_outlined,
                    title: 'Available to Play Status',
                    subtitle: 'Let nearby players see when you are online',
                    value: s.showOnlineStatus,
                    onChanged: _controller.setShowOnlineStatus,
                  ),
                  SettingsSwitchTile(
                    icon: Icons.location_on_outlined,
                    title: 'Approximate Location',
                    subtitle: 'Share general distance on Discover & Matches',
                    value: s.shareApproxLocation,
                    onChanged: _controller.setShareApproxLocation,
                  ),
                  SettingsSwitchTile(
                    icon: Icons.mark_chat_unread_outlined,
                    title: 'Messages from Anyone',
                    subtitle: 'Allow DMs outside your connections',
                    value: s.allowNonConnDms,
                    onChanged: _controller.setAllowNonConnDms,
                  ),
                  SettingsSwitchTile(
                    icon: Icons.history_rounded,
                    title: 'Public Match History',
                    subtitle: 'Show recent results and win rate on profile',
                    value: s.showMatchHistory,
                    onChanged: _controller.setShowMatchHistory,
                  ),
                ],
              ),
              const SettingsSectionTitle('Security'),
              SettingsCard(
                children: [
                  SettingsNavTile(
                    icon: Icons.lock_outline_rounded,
                    title: 'Change Password',
                    onTap: () => PrivacyDialogs.showChangePassword(context),
                  ),
                  SettingsNavTile(
                    icon: Icons.block_rounded,
                    title: 'Blocked Users',
                    onTap: () => PrivacyDialogs.showBlockedUsers(context),
                  ),
                ],
              ),
              const SettingsSectionTitle('Danger Zone'),
              SettingsCard(
                children: [
                  SettingsNavTile(
                    icon: Icons.delete_forever_outlined,
                    title: 'Delete Account',
                    iconColor: AppColors.errorRed,
                    titleColor: AppColors.errorRed,
                    onTap: () => PrivacyDialogs.showDeleteAccount(context),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}