import 'package:flutter/material.dart';
import '../../../models/player/nearby_player_model.dart';
import '../../../theme/app_colors.dart';
import 'nearby_player_avatar.dart';

/// Cartão/linha da lista de jogadores próximos reais com avatar em círculo.
/// Ao tocar, notifica `onTap` para abrir o perfil do jogador (`ProfileScreen`).
class NearbyPlayerListTile extends StatelessWidget {
  final NearbyPlayerModel player;
  final VoidCallback onTap;

  const NearbyPlayerListTile({
    super.key,
    required this.player,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final statusText = player.isReady ? 'Available to play' : 'Nearby';
    final subtitleParts = <String>[
      '~${player.distanceLabel}',
      statusText,
      if (player.game.trim().isNotEmpty) player.game.trim().toUpperCase(),
    ];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              // Foto de perfil em círculo com indicador de estado
              NearbyPlayerAvatar(
                name: player.name,
                avatarUrl: player.avatarUrl,
                size: 46,
                borderColor: player.isReady
                    ? AppColors.accentCyan
                    : AppColors.cardBorder,
                showReadyDot: true,
                isReady: player.isReady,
              ),
              const SizedBox(width: 12),

              // Nome do jogador e distância aproximada
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      player.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitleParts.join(' · '),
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

              // Indicação de que o perfil pode ser aberto
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}