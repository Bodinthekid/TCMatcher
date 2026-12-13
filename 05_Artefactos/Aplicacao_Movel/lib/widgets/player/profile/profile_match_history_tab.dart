// Separador do histórico de partidas do perfil.
import 'package:flutter/material.dart';
import '../../../models/player/player_profile_data.dart';
import '../../../theme/app_colors.dart';
import '../../shared/profile_stat_card.dart';
import '../../shared/shared_widgets.dart';

class ProfileMatchHistoryTab extends StatelessWidget {
  final PlayerProfileData profileData;

  const ProfileMatchHistoryTab({super.key, required this.profileData});

  Widget _buildHistory() {
    if (profileData.matches.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: const Text(
          'No matches recorded yet',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: List.generate(profileData.matches.length, (i) {
          final m = profileData.matches[i];
          return Column(
            children: [
              MatchLogRow(isWin: m.isWin, opponent: m.opponent, gameFormat: m.gameFormat, score: m.score, dateLabel: m.dateLabel),
              if (i < profileData.matches.length - 1) const Divider(color: AppColors.cardBorder, height: 1),
            ],
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('This week', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Row(
          children: [
            ProfileStatCard(value: profileData.weeklyMatches.toString(), label: 'matches'),
            const SizedBox(width: 10),
            ProfileStatCard(value: '${profileData.winRate}%', label: 'win rate'),
          ],
        ),
        const SizedBox(height: 22),
        const Text('Match history', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        _buildHistory(),
      ],
    );
  }
}
