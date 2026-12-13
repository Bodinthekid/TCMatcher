import 'package:flutter/material.dart';
import '../../../models/player/nearby_player_model.dart';
import '../../../theme/app_colors.dart';
import 'nearby_player_actions.dart';

class NearbyPlayersSliverList extends StatelessWidget {
  final List<NearbyPlayerModel> players;
  final bool isLoading;
  final ValueChanged<NearbyPlayerModel>? onPlayerTap;

  const NearbyPlayersSliverList({
    super.key,
    required this.players,
    required this.isLoading,
    this.onPlayerTap,
  });

  @override
  Widget build(BuildContext context) {
    if (players.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Text(
            isLoading
                ? 'Searching nearby players...'
                : 'No active players nearby right now.',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ),
      );
    }

    return SliverList.separated(
      itemCount: players.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final player = players[index];
        final avatarUrl = player.avatarUrl?.trim();
        final hasAvatar = avatarUrl != null &&
            avatarUrl.isNotEmpty &&
            (avatarUrl.startsWith('http://') ||
                avatarUrl.startsWith('https://'));

        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => onPlayerTap?.call(player),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  // Foto circular com fallback seguro caso não exista ou falhe o download
                  ClipOval(
                    child: Container(
                      width: 44,
                      height: 44,
                      color: AppColors.surface,
                      child: hasAvatar
                          ? Image.network(
                              avatarUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Center(
                                child: Text(
                                  player.name.isNotEmpty
                                      ? player.name[0].toUpperCase()
                                      : 'P',
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            )
                          : Center(
                              child: Text(
                                player.name.isNotEmpty
                                    ? player.name[0].toUpperCase()
                                    : 'P',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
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
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '~${player.distanceLabel}',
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
                  // Mensagem e desafio direto (tocar no resto da linha abre o perfil)
                  if (player.userId > 0) NearbyPlayerActions(player: player),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}