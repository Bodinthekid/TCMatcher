import 'package:flutter/material.dart';
import '../../../controllers/player/match_history_controller.dart';
import '../../../models/player/match_record_model.dart';
import '../../../models/player/player_profile_data.dart';
import '../../../theme/app_colors.dart';
import 'confirm_match_sheet.dart';

class ProfileMatchesTab extends StatelessWidget {
  final String playerName;

  const ProfileMatchesTab({super.key, required this.playerName});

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
              Text(value, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
            ],
          ),
        ),
      );

  Widget _pendingCard(BuildContext context, MatchRecordModel m) {
    final isDisputed = m.status == MatchValidationStatus.disputed;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDisputed ? AppColors.errorRed : AppColors.accentCyan),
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
                  '${m.gameFormat} · ${m.votes.length}/${m.participants.length} confirmed',
                  style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => showConfirmMatchSheet(
              context: context,
              match: m,
              currentPlayer: playerName,
            ),
            child: const Text('Confirm', style: TextStyle(color: AppColors.accentCyan, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _matchRow(PlayerMatchData m) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: m.isWin ? AppColors.winGreenBg : AppColors.lossRedBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                m.isWin ? 'W' : 'L',
                style: TextStyle(color: m.isWin ? AppColors.winGreen : AppColors.lossRed, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.opponent, style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w700)),
                  Text(m.gameFormat, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(m.score, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                Text(m.dateLabel, style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5)),
              ],
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final controller = MatchHistoryController.instance;
    return ListenableBuilder(
      listenable: controller,
      builder: (_, _) {
        final pending = controller.pendingFor(playerName);
        final history = controller.historyFor(playerName);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (pending.isNotEmpty) ...[
              const Text('Awaiting validation', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              ...pending.map((m) => _pendingCard(context, m)),
              const SizedBox(height: 14),
            ],
            const Text('This week', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Row(
              children: [
                _statCard('${controller.weeklyMatchesFor(playerName)}', 'matches'),
                const SizedBox(width: 12),
                _statCard('${controller.winRateFor(playerName)}%', 'win rate'),
              ],
            ),
            const SizedBox(height: 22),
            const Text('Match history', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            if (history.isEmpty)
              const Text('No validated matches yet.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13))
            else
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  children: List.generate(history.length, (i) => Column(
                        children: [
                          _matchRow(history[i]),
                          if (i < history.length - 1) const Divider(color: AppColors.cardBorder, height: 1),
                        ],
                      )),
                ),
              ),
          ],
        );
      },
    );
  }
}