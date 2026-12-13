// Botões de ação de um torneio (inscrever, editar, terminar, apagar), conforme quem vê.
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class TournamentActionButtons extends StatelessWidget {
  final bool isCreator;
  final bool isFinished;
  final bool isLoading;
  final VoidCallback onEditTap;
  final VoidCallback onDeleteTap;
  final VoidCallback onJoinTap;
  final VoidCallback? onFinishTap;

  const TournamentActionButtons({
    super.key,
    required this.isCreator,
    this.isFinished = false,
    required this.isLoading,
    required this.onEditTap,
    required this.onDeleteTap,
    required this.onJoinTap,
    this.onFinishTap,
  });

  @override
  Widget build(BuildContext context) {
    if (isFinished) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.winGreenBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.winGreen.withValues(alpha: 0.5)),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.emoji_events_rounded, color: AppColors.winGreen, size: 18),
            SizedBox(width: 8),
            Text(
              'Tournament Finished',
              style: TextStyle(
                color: AppColors.winGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    if (!isCreator) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryPurple,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: isLoading ? null : onJoinTap,
          child: isLoading
              ? const CircularProgressIndicator(color: Colors.white)
              : const Text(
                  'Join Tournament',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      );
    }

    return Column(
      children: [
        if (onFinishTap != null) ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentCyan,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.emoji_events_outlined, size: 18),
              label: const Text(
                'Finish & Assign Placements',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              onPressed: isLoading ? null : onFinishTap,
            ),
          ),
          const SizedBox(height: 10),
        ],
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryPurple,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.edit, color: Colors.white, size: 18),
            label: const Text(
              'Manage & Edit Tournament',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            onPressed: isLoading ? null : onEditTap,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.redAccent,
              side: const BorderSide(color: Colors.redAccent),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text(
              'Delete Tournament',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            onPressed: isLoading ? null : onDeleteTap,
          ),
        ),
      ],
    );
  }
}
