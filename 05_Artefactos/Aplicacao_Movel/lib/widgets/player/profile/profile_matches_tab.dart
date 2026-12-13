import 'package:flutter/material.dart';
import '../../../controllers/player/match_controller.dart';
import '../../../models/player/match_models.dart';
import '../../../models/player/player_profile_data.dart';
import '../../../theme/app_colors.dart';
import '../matchmaking/confirm_match_result_sheet.dart';
import '../matchmaking/rate_opponents_sheet.dart';
import 'profile_all_time_stats.dart';

class ProfileMatchesTab extends StatelessWidget {
  final PlayerProfileData profileData;
  final bool isOwnProfile;
  final Future<void> Function()? onDataChanged;

  const ProfileMatchesTab({
    super.key,
    required this.profileData,
    this.isOwnProfile = true,
    this.onDataChanged,
  });

  Widget _statCard(String value, String label) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _pendingCard(BuildContext context, ActiveMatch m) {
    final isDisputed = m.isDisputed;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDisputed ? AppColors.errorRed : AppColors.accentCyan,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isDisputed ? 'Disputed Result' : 'Pending Confirmation',
                  style: TextStyle(
                    color: isDisputed ? AppColors.errorRed : AppColors.accentCyan,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${m.title} · ${m.votedCount}/${m.acceptedCount} confirmed',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () async {
              final changed = await showConfirmMatchResultSheet(
                context: context,
                match: m,
              );
              if (changed == true) {
                await onDataChanged?.call();
              }
            },
            child: const Text(
              'Confirm',
              style: TextStyle(
                color: AppColors.accentCyan,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _matchRow(BuildContext context, PlayerMatchData m) {
    final badgeText = m.isDraw ? 'D' : (m.isWin ? 'W' : 'L');
    final badgeColor = m.isDraw
        ? AppColors.accentCyan
        : (m.isWin ? AppColors.winGreen : AppColors.lossRed);
    final badgeBg = m.isDraw
        ? AppColors.accentCyanDark
        : (m.isWin ? AppColors.winGreenBg : AppColors.lossRedBg);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              badgeText,
              style: TextStyle(color: badgeColor, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.opponent,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  m.gameFormat,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isOwnProfile &&
              m.matchId != null &&
              m.unratedOpponents.isNotEmpty) ...[
            TextButton.icon(
              onPressed: () async {
                final rated = await showRateOpponentsSheet(
                  context: context,
                  matchId: m.matchId!,
                  matchTitle: m.gameFormat,
                  opponents: m.unratedOpponents,
                );
                if (rated == true) {
                  await onDataChanged?.call();
                }
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.star_outline_rounded,
                  color: AppColors.pokemonGold, size: 15),
              label: const Text(
                'Rate',
                style: TextStyle(
                  color: AppColors.pokemonGold,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          // Revanche: mesmos jogadores, jogo e formato (até 24 h depois)
          if (isOwnProfile && m.canRematch) ...[
            SizedBox(
              width: 32,
              height: 32,
              child: IconButton(
                tooltip: 'Rematch',
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.replay_rounded, color: AppColors.accentCyan, size: 20),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final error = await MatchController.instance.rematch(m.matchId!);
                  messenger.showSnackBar(SnackBar(
                    content: Text(error ?? 'Rematch invite sent. Check "Your matches".'),
                  ));
                },
              ),
            ),
            const SizedBox(width: 6),
          ],
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                m.score,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                m.dateLabel,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final matchController = MatchController.instance;

    return ListenableBuilder(
      listenable: matchController,
      builder: (_, _) {
        final pending = isOwnProfile
            ? matchController.awaitingConfirmationMatches
            : const <ActiveMatch>[];
        final history = profileData.matches;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (pending.isNotEmpty) ...[
              const Text(
                'Awaiting validation',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              ...pending.map((m) => _pendingCard(context, m)),
              const SizedBox(height: 14),
            ],
            const Text(
              'This week',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _statCard('${profileData.weeklyMatches}', 'matches'),
                const SizedBox(width: 12),
                _statCard('${profileData.winRate}%', 'win rate'),
              ],
            ),
            const SizedBox(height: 22),
            const Text(
              'All time',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            if (profileData.allTimeStats.isEmpty)
              const Text(
                'No confirmed matches yet.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              )
            else
              ProfileAllTimeStats(stats: profileData.allTimeStats),
            if (profileData.abandonedCount > 0) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.exit_to_app_rounded, color: AppColors.errorRed, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${profileData.abandonedCount} abandoned '
                      '${profileData.abandonedCount == 1 ? 'match' : 'matches'} (counted as losses)',
                      style: const TextStyle(color: AppColors.errorRed, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 22),
            const Text(
              'Match history',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            if (history.isEmpty)
              const Text(
                'No validated matches yet.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  children: List.generate(
                    history.length,
                    (i) => Column(
                      children: [
                        _matchRow(context, history[i]),
                        if (i < history.length - 1)
                          const Divider(color: AppColors.cardBorder, height: 1),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
