import 'package:flutter/material.dart';
import '../../../controllers/player/match_controller.dart';
import '../../../models/player/matchmaking_models.dart';
import '../../../theme/app_colors.dart';
import '../../shared/fit_label.dart';
import '../../shared/shared_widgets.dart';

/// Barra da mesa multiplayer (ex.: Commander) que está a ser montada.
class TableBar extends StatelessWidget {
  final MatchController controller;
  final GameFormat format;
  final VoidCallback onSendInvites;

  const TableBar({
    super.key,
    required this.controller,
    required this.format,
    required this.onSendInvites,
  });

  @override
  Widget build(BuildContext context) {
    final players = controller.tablePlayers;
    final total = players.length + 1;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.accentCyanDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.accentCyan.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.table_restaurant_outlined, color: AppColors.accentCyan, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${format.name} table · $total/${format.maxPlayers} players',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (players.isNotEmpty)
                TextButton(
                  onPressed: controller.clearTable,
                  child: const Text('Clear'),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (players.isEmpty)
            const Text(
              'Tap "Add to table" on the players you want to invite (search works too).',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            )
          else
            Row(
              children: [
                // Avatares sobrepostos: ocupam pouco espaço com 1 ou 5 jogadores.
                Expanded(
                  child: SizedBox(
                    height: 32,
                    child: Stack(
                      children: [
                        for (var i = 0; i < players.length; i++)
                          Positioned(
                            left: i * 22.0,
                            child: UserAvatar(
                              imageUrl: players[i].avatarUrl,
                              size: 32,
                              statusColor: players[i].statusColor,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: SizedBox(
                    height: 40,
                    child: ElevatedButton(
                      onPressed: onSendInvites,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryPurple,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: FitLabel(
                        'Send ${players.length} invite${players.length == 1 ? '' : 's'}',
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
