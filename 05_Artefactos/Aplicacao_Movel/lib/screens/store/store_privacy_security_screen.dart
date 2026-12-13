// Privacidade e segurança da conta de loja.
import 'package:flutter/material.dart';
import '../../controllers/store/store_settings_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shared/settings/privacy_dialogs.dart';
import '../../widgets/shared/settings/settings_nav_tile.dart';
import '../../widgets/shared/settings/settings_section_card.dart';
import '../../widgets/shared/settings/settings_switch_tile.dart';

class StorePrivacySecurityScreen extends StatefulWidget {
  const StorePrivacySecurityScreen({super.key});

  @override
  State<StorePrivacySecurityScreen> createState() => _StorePrivacySecurityScreenState();
}

class _StorePrivacySecurityScreenState extends State<StorePrivacySecurityScreen> {
  final _controller = StoreSettingsController();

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
              const SettingsSectionTitle('Store Visibility'),
              SettingsCard(
                children: [
                  SettingsSwitchTile(
                    icon: Icons.map_outlined,
                    title: 'Show on Discover Map',
                    subtitle: 'Let nearby players find your store location',
                    value: s.showOnDiscoverMap,
                    onChanged: _controller.setShowOnDiscoverMap,
                  ),
                  SettingsSwitchTile(
                    icon: Icons.groups_outlined,
                    title: 'Open Community Joins',
                    subtitle: 'Allow any player to join your store channels',
                    value: s.openCommunityJoins,
                    onChanged: _controller.setOpenCommunityJoins,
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
                ],
              ),
              const SettingsSectionTitle('Danger Zone'),
              SettingsCard(
                children: [
                  SettingsNavTile(
                    icon: Icons.delete_forever_outlined,
                    title: 'Delete Store Account',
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