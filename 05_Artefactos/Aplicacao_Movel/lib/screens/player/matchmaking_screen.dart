import 'package:flutter/material.dart';
import '../../controllers/player/matchmaking_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/matchmaking/matchmaking_action_button.dart';
import '../../widgets/player/matchmaking/matchmaking_header.dart';
import '../../widgets/player/matchmaking/matchmaking_status_banner.dart';
import '../../widgets/player/matchmaking/players_section.dart';
import '../../widgets/player/matchmaking/strong_match_card.dart';
import '../shared/settings_screen.dart';

class MatchmakingScreen extends StatelessWidget {
  const MatchmakingScreen({super.key});

  void _openSettings(BuildContext context) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = MatchmakingController.instance;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MatchmakingHeader(onSettingsTap: () => _openSettings(context)),
          const SizedBox(height: 20),
          const MatchmakingStatusBanner(),
          const SizedBox(height: 16),
          const StrongMatchCard(),
          const SizedBox(height: 16),
          const PlayersSection(),
          const SizedBox(height: 16),
          MatchmakingActionButton(
            onPressed: () {
              // Active filters: controller.preferences
              debugPrint('Matchmaking started: ${controller.preferences.formattedDistance}');
            },
          ),
          const SizedBox(height: 10),
          const Center(
            child: Text(
              'Only your game preferences and approximate distance are shared.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 11.5),
            ),
          ),
        ],
      ),
    );
  }
}