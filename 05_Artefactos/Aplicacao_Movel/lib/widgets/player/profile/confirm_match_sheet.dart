// Folha para confirmar o resultado de uma partida.
import 'package:flutter/material.dart';
import '../../../controllers/player/match_history_controller.dart';
import '../../../models/player/match_record_model.dart';
import '../../../theme/app_colors.dart';

void showConfirmMatchSheet({
  required BuildContext context,
  required MatchRecordModel match,
  required String currentPlayer,
}) {
  String? selectedWinner = match.votes[currentPlayer];

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (_, setState) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Confirm Match Winner',
                style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                '${match.gameFormat} · ${match.score} — All players must agree to validate.',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              ...match.participants.map((p) {
                final selected = selectedWinner == p;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
        // Material próprio: a cor e o efeito de toque da ListTile ficam visíveis
        type: MaterialType.transparency,
        child: ListTile(
                    onTap: () => setState(() => selectedWinner = p),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: selected ? AppColors.accentCyan : AppColors.cardBorder,
                      ),
                    ),
                    tileColor: AppColors.background,
                    title: Text(p, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    trailing: Icon(
                      selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                      color: selected ? AppColors.accentCyan : AppColors.textMuted,
                    ),
                  ),
      ),
                );
              }),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: selectedWinner == null
                      ? null
                      : () {
                          MatchHistoryController.instance.submitVote(
                            matchId: match.id,
                            voter: currentPlayer,
                            votedWinner: selectedWinner!,
                          );
                          Navigator.pop(ctx);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Confirm Winner', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}