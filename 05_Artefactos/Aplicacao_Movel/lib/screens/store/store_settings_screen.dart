// Definições da conta de loja.
import 'package:flutter/material.dart';
import '../../controllers/store/store_settings_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shared/settings/settings_nav_tile.dart';
import '../../widgets/shared/settings/settings_section_card.dart';
import '../../widgets/shared/settings/settings_switch_tile.dart';
import 'store_help_support_screen.dart';
import 'store_privacy_security_screen.dart';

class StoreSettingsScreen extends StatefulWidget {
  const StoreSettingsScreen({super.key});

  @override
  State<StoreSettingsScreen> createState() => _StoreSettingsScreenState();
}

class _StoreSettingsScreenState extends State<StoreSettingsScreen> {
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
            title: const Text('Store Settings', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              const SettingsSectionTitle('Notifications'),
              SettingsCard(
                children: [
                  SettingsSwitchTile(
                    icon: Icons.notifications_active_outlined,
                    title: 'Push Notifications',
                    subtitle: 'Master switch for all store alerts',
                    value: s.pushEnabled,
                    onChanged: _controller.setPushEnabled,
                  ),
                  if (s.pushEnabled) ...[
                    SettingsSwitchTile(
                      icon: Icons.emoji_events_outlined,
                      title: 'Tournament Sign-ups',
                      subtitle: 'Alerts when players join your events',
                      value: s.tournamentSignups,
                      onChanged: _controller.setTournamentSignups,
                    ),
                    SettingsSwitchTile(
                      icon: Icons.forum_outlined,
                      title: 'Community Messages',
                      subtitle: 'New posts and mentions in store channels',
                      value: s.communityMessages,
                      onChanged: _controller.setCommunityMessages,
                    ),
                    SettingsSwitchTile(
                      icon: Icons.star_outline_rounded,
                      title: 'New Store Reviews',
                      subtitle: 'When players rate your store or events',
                      value: s.newReviews,
                      onChanged: _controller.setNewReviews,
                    ),
                    SettingsSwitchTile(
                      icon: Icons.schedule_rounded,
                      title: 'Event Reminders',
                      subtitle: 'Reminders before scheduled tournaments start',
                      value: s.eventReminders,
                      onChanged: _controller.setEventReminders,
                    ),
                  ],
                ],
              ),
              const SettingsSectionTitle('Store Preferences'),
              SettingsCard(
                children: [
                  SettingsSwitchTile(
                    icon: Icons.table_restaurant_outlined,
                    title: 'Show Table Availability',
                    subtitle: 'Display open play tables on your store profile',
                    value: s.showTableAvailability,
                    onChanged: _controller.setShowTableAvailability,
                  ),
                ],
              ),
              const SettingsSectionTitle('Account & Support'),
              SettingsCard(
                children: [
                  SettingsNavTile(
                    icon: Icons.shield_outlined,
                    title: 'Privacy & Security',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StorePrivacySecurityScreen())),
                  ),
                  SettingsNavTile(
                    icon: Icons.help_outline_rounded,
                    title: 'Help & Support',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StoreHelpSupportScreen())),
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