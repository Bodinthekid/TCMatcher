// Ajuda e suporte para contas de loja.
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shared/settings/help_support_dialogs.dart';
import '../../widgets/shared/settings/settings_nav_tile.dart';
import '../../widgets/shared/settings/settings_section_card.dart';

class StoreHelpSupportScreen extends StatelessWidget {
  const StoreHelpSupportScreen({super.key});

  static const List<(String, String)> _faqs = [
    (
      'How do I get my store verified?',
      'Contact our partner support team with your store address and business details to receive the verified badge on Discover.',
    ),
    (
      'How do I create or edit tournaments?',
      'Go to the Events tab, tap the create button to publish an event, or tap any event you created to edit or cancel it.',
    ),
    (
      'How do I manage community channels?',
      'Open the Community tab and use the channels list to add new text or announcement channels for your players.',
    ),
    (
      'Can I hide my store from the map temporarily?',
      'Yes. Toggle off "Show on Discover Map" inside Privacy & Security whenever your store is closed for renovations or holidays.',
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
          const SettingsSectionTitle('Store FAQs'),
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
          const SettingsSectionTitle('Partner Support'),
          SettingsCard(
            children: [
              SettingsNavTile(
                icon: Icons.bug_report_outlined,
                title: 'Report a Bug',
                onTap: () => HelpSupportDialogs.showContact(context, title: 'Report a Bug'),
              ),
              SettingsNavTile(
                icon: Icons.support_agent_rounded,
                title: 'Contact Store Support',
                subtitle: 'partners@tcmatcher.app',
                onTap: () => HelpSupportDialogs.showContact(context, title: 'Contact Store Support'),
              ),
            ],
          ),
          const SettingsSectionTitle('Legal'),
          SettingsCard(
            children: [
              SettingsNavTile(
                icon: Icons.description_outlined,
                title: 'Store Partner Terms',
                onTap: () => HelpSupportDialogs.showLegal(
                  context,
                  'Store Partner Terms',
                  'Stores using TCMatcher agree to keep tournament schedules, entry fees, and store hours accurate for local players.',
                ),
              ),
              SettingsNavTile(
                icon: Icons.privacy_tip_outlined,
                title: 'Privacy Policy',
                onTap: () => HelpSupportDialogs.showLegal(
                  context,
                  'Privacy Policy',
                  'TCMatcher only uses your store details to display your profile, map pin, community channels, and hosted events.',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}