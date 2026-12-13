// Definições do jogador (notificações, matchmaking, unidades, conta e suporte).
import 'package:flutter/material.dart';
import '../../controllers/player/matchmaking_controller.dart';
import '../../controllers/shared/settings_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/matchmaking/matchmaking_preferences_card.dart';
import '../../widgets/shared/settings/settings_nav_tile.dart';
import '../../widgets/shared/settings/settings_section_card.dart';
import '../../widgets/shared/settings/settings_switch_tile.dart';
import 'help_support_screen.dart';
import 'onboarding_tutorial_screen.dart';
import 'privacy_security_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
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
            title: const Text('Settings', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              const SettingsSectionTitle('Matchmaking Filters'),
              MatchmakingPreferencesCard(controller: MatchmakingController.instance),
              const SettingsSectionTitle('Notifications'),
              SettingsCard(
                children: [
                  SettingsSwitchTile(
                    icon: Icons.notifications_active_outlined,
                    title: 'Push Notifications',
                    subtitle: 'Master switch for all app alerts',
                    value: s.pushEnabled,
                    onChanged: _controller.setPushEnabled,
                  ),
                  if (s.pushEnabled) ...[
                    SettingsSwitchTile(
                      icon: Icons.bolt_rounded,
                      title: 'Matchmaking Alerts',
                      subtitle: 'Nearby players ready for your favorite TCGs',
                      value: s.matchAlerts,
                      onChanged: _controller.setMatchAlerts,
                    ),
                    SettingsSwitchTile(
                      icon: Icons.forum_outlined,
                      title: 'Community & DMs',
                      subtitle: 'New messages and store channel mentions',
                      value: s.communityDms,
                      onChanged: _controller.setCommunityDms,
                    ),
                    SettingsSwitchTile(
                      icon: Icons.emoji_events_outlined,
                      title: 'Tournament Reminders',
                      subtitle: 'Upcoming local events and check-ins',
                      value: s.tournamentReminders,
                      onChanged: _controller.setTournamentReminders,
                    ),
                    SettingsSwitchTile(
                      icon: Icons.person_add_alt_1_outlined,
                      title: 'Connection Requests',
                      subtitle: 'When a player wants to connect',
                      value: s.connectionRequests,
                      onChanged: _controller.setConnectionRequests,
                    ),
                  ],
                ],
              ),
              const SettingsSectionTitle('Preferences'),
              SettingsCard(
                children: [
                  SettingsSwitchTile(
                    icon: Icons.straighten_rounded,
                    title: 'Use Miles (mi)',
                    subtitle: 'Show distances in miles instead of kilometers',
                    value: !s.useKm,
                    onChanged: (useMiles) => _controller.setUseKm(!useMiles),
                  ),
                ],
              ),
              const SettingsSectionTitle('Account & Support'),
              SettingsCard(
                children: [
                  SettingsNavTile(
                    icon: Icons.shield_outlined,
                    title: 'Privacy & Security',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacySecurityScreen())),
                  ),
                  SettingsNavTile(
                    icon: Icons.school_outlined,
                    title: 'App Tutorial',
                    onTap: () => OnboardingTutorialScreen.open(context),
                  ),
                  SettingsNavTile(
                    icon: Icons.help_outline_rounded,
                    title: 'Help & Support',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpSupportScreen())),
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