// Ajuda e suporte do jogador: perguntas frequentes e contactos.
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shared/settings/help_support_dialogs.dart';
import '../../widgets/shared/settings/settings_nav_tile.dart';
import '../../widgets/shared/settings/settings_section_card.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  static const List<(String, String)> _faqs = [
    (
      'How does Matchmaking work?',
      'Set your radius, start time and play style in Matches to find nearby TCG players.',
    ),
    (
      'Is my exact location shared?',
      'No. Only your approximate distance is shown, and you can disable it in Privacy & Security.',
    ),
    (
      'How do I join a store community?',
      'Open Community and tap the + button on the left rail to join local stores.',
    ),
    (
      'Can I create private tournaments?',
      'Yes. In Events, tap create and enable the Private toggle before publishing.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Help & Support', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          const SettingsSectionTitle('Frequently Asked Questions'),
          SettingsCard(
            children: _faqs.map((faq) {
              return Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  iconColor: AppColors.accentCyan,
                  collapsedIconColor: AppColors.textMuted,
                  title: Text(faq.$1, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  children: [Text(faq.$2, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13))],
                ),
              );
            }).toList(),
          ),
          const SettingsSectionTitle('Contact Us'),
          SettingsCard(
            children: [
              SettingsNavTile(
                icon: Icons.bug_report_outlined,
                title: 'Report a Bug',
                onTap: () => HelpSupportDialogs.showContact(context, title: 'Report a Bug'),
              ),
              SettingsNavTile(
                icon: Icons.support_agent_rounded,
                title: 'Contact Support',
                subtitle: 'support@tcmatcher.app',
                onTap: () => HelpSupportDialogs.showContact(context, title: 'Contact Support'),
              ),
            ],
          ),
          const SettingsSectionTitle('Legal'),
          SettingsCard(
            children: [
              SettingsNavTile(
                icon: Icons.description_outlined,
                title: 'Terms of Service',
                onTap: () => HelpSupportDialogs.showLegal(
                  context,
                  'Terms of Service',
                  'By using TCMatcher, you agree to treat players and stores respectfully and keep event info accurate.',
                ),
              ),
              SettingsNavTile(
                icon: Icons.privacy_tip_outlined,
                title: 'Privacy Policy',
                onTap: () => HelpSupportDialogs.showLegal(
                  context,
                  'Privacy Policy',
                  'TCMatcher only stores data needed for your profile, connections and local discovery.',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}