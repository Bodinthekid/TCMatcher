import 'package:flutter/material.dart';
import '../../../controllers/player/matchmaking_controller.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/game_visuals.dart';

/// Cartão do topo: jogo/formato escolhidos e nº de jogadores encontrados.
/// Tocar abre a escolha de jogo e formato.
class MatchmakingStatusBanner extends StatelessWidget {
  final MatchmakingController controller;
  final VoidCallback onEditGame;

  const MatchmakingStatusBanner({
    super.key,
    required this.controller,
    required this.onEditGame,
  });

  @override
  Widget build(BuildContext context) {
    final prefs = controller.preferences;
    final visuals = GameVisuals.of(prefs.gameId);
    final format = controller.selectedFormat;
    final details = [
      format == null ? 'Any format' : '${format.name} · ${format.playersLabel}',
      prefs.playStyle.label,
    ].join(' · ');

    return InkWell(
      onTap: onEditGame,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF231D49), Color(0xFF191630)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppColors.primaryPurple.withValues(alpha: 0.6),
            width: 1.2,
          ),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(
                  child: Text(
                  'LOOKING FOR',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
                ),
                if (controller.hasSearchedCandidates &&
                    !controller.isLoadingCandidates &&
                    !controller.needsLocation)
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: AppColors.accentCyan,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${controller.candidates.length} available',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: visuals.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: visuals.color.withValues(alpha: 0.5)),
                  ),
                  child: Icon(visuals.icon, color: visuals.color, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        controller.selectedGameName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        details,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.edit_outlined, color: AppColors.accentCyan, size: 20),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
