import 'package:flutter/material.dart';
import '../../../models/player/player_stats_models.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/game_visuals.dart';

/// Estatísticas de sempre: total, V-D-E e win rate, com detalhe por jogo e formato.
/// Win rate = (vitórias + 0,5 × empates) / partidas.
class ProfileAllTimeStats extends StatelessWidget {
  final PlayerAllTimeStats stats;

  const ProfileAllTimeStats({super.key, required this.stats});

  Widget _metric(String value, String label) => Expanded(
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
            ),
          ],
        ),
      );

  Widget _lineText(StatsLine line) => Text(
        '${line.matches} · ${line.record} · ${line.winRate}%',
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final overall = stats.overall;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Row(
              children: [
                _metric('${overall.matches}', 'matches'),
                _metric(overall.record, 'W-L-D'),
                _metric('${overall.winRate}%', 'win rate'),
              ],
            ),
          ),
          if (stats.byGame.isNotEmpty) ...[
            const Divider(color: AppColors.cardBorder, height: 1),
            Theme(
              // Remove as linhas de separação do ExpansionTile
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: Column(
                children: stats.byGame.map((g) {
                  final visuals = GameVisuals.of(g.gameId);
                  return ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                    childrenPadding: const EdgeInsets.fromLTRB(52, 0, 14, 10),
                    iconColor: AppColors.textSecondary,
                    collapsedIconColor: AppColors.textSecondary,
                    leading: Icon(visuals.icon, color: visuals.color, size: 20),
                    title: Text(
                      g.gameName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: _lineText(g.line),
                    children: g.formats
                        .map(
                          (f) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    f.formatName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white, fontSize: 13),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _lineText(f.line),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  );
                }).toList(),
              ),
            ),
          ],
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 4, 14, 12),
            child: Text(
              'matches · wins-losses-draws · win rate (a draw counts as half a win)',
              style: TextStyle(color: AppColors.textMuted, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}
