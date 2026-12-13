import 'package:flutter/material.dart';
import '../../../controllers/player/matchmaking_controller.dart';
import '../../../models/player/matchmaking_models.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/game_visuals.dart';
import '../../shared/fit_label.dart';
import '../../shared/open_direct_message.dart';
import '../../shared/player_profile_avatar_link.dart';
import '../../shared/shared_widgets.dart';

/// Abre a conversa direta com o jogador (não precisa de ser conexão).
void openDirectMessageWith(BuildContext context, MatchmakingPlayer player) {
  openDirectMessage(
    context,
    userId: player.id,
    name: player.name,
    username: player.username,
    avatarUrl: player.avatarUrl,
    statusColor: player.statusColor,
    statusLabel: player.statusLabel,
    favoriteGame: player.games.isEmpty ? 'TCG' : player.games.first.name,
  );
}

/// Cartão de um jogador no matchmaking (lista de disponíveis ou busca).
class MatchmakingPlayerCard extends StatelessWidget {
  final MatchmakingPlayer player;
  final MatchmakingController controller;
  final bool isHighlighted;

  /// Ação principal: "Challenge" (1x1) ou "Add to table" (Commander).
  final String challengeLabel;
  final IconData challengeIcon;
  final VoidCallback? onChallenge;

  /// Verdadeiro quando o jogador já está na mesa que está a ser montada.
  final bool challengeSelected;

  const MatchmakingPlayerCard({
    super.key,
    required this.player,
    required this.controller,
    this.isHighlighted = false,
    this.challengeLabel = 'Challenge',
    this.challengeIcon = Icons.bolt,
    this.onChallenge,
    this.challengeSelected = false,
  });

  Future<void> _connect(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await controller.sendConnectionRequest(player.id);
    messenger.showSnackBar(
      SnackBar(
        content: Text(error ?? 'Connection request sent to ${player.name}.'),
      ),
    );
  }

  Widget _gameBadges() {
    if (player.games.isEmpty) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: player.games.map((g) {
        final v = GameVisuals.of(g.id);
        return Tooltip(
          message: g.name,
          child: Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              color: v.color.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(color: v.color.withValues(alpha: 0.45)),
            ),
            child: Icon(v.icon, color: v.color, size: 14),
          ),
        );
      }).toList(),
    );
  }

  Widget _squareButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
    Color color = Colors.white,
    Widget? child,
  }) {
    return SizedBox(
      width: 44,
      height: 40,
      child: Tooltip(
        message: tooltip,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            foregroundColor: color,
            side: const BorderSide(color: AppColors.cardBorder),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: child ?? Icon(icon, size: 18),
        ),
      ),
    );
  }

  Widget _actions(BuildContext context) {
    final requested = controller.isConnectionRequested(player.id);
    final sending = controller.isConnectionSending(player.id);

    final Widget connectButton;
    if (player.isConnection) {
      connectButton = _squareButton(
        icon: Icons.how_to_reg_rounded,
        tooltip: 'Connected',
        color: AppColors.accentCyan,
        onPressed: null,
      );
    } else if (requested) {
      connectButton = _squareButton(
        icon: Icons.schedule_rounded,
        tooltip: 'Connection requested',
        onPressed: null,
      );
    } else {
      connectButton = _squareButton(
        icon: Icons.person_add_alt_1_rounded,
        tooltip: 'Connect',
        onPressed: sending ? null : () => _connect(context),
        child: sending
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : null,
      );
    }

    final canChallenge = onChallenge != null;
    final label = challengeLabel;

    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 40,
            child: ElevatedButton(
              onPressed: canChallenge ? onChallenge : null,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                backgroundColor: challengeSelected
                    ? AppColors.accentCyanDark
                    : AppColors.primaryPurple,
                foregroundColor:
                    challengeSelected ? AppColors.accentCyan : Colors.white,
                disabledBackgroundColor: AppColors.surfaceLight,
                disabledForegroundColor: AppColors.textMuted,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: FitLabel(
                label,
                icon: !canChallenge
                    ? Icons.lock_outline_rounded
                    : (challengeSelected ? Icons.check_rounded : challengeIcon),
                iconSize: 17,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _squareButton(
          icon: Icons.chat_bubble_outline_rounded,
          tooltip: 'Message',
          onPressed: () => openDirectMessageWith(context, player),
        ),
        const SizedBox(width: 8),
        connectButton,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final subtitleParts = [
      if (player.handle.isNotEmpty) player.handle,
      if (player.distanceLabel != null) player.distanceLabel!,
      player.playStyleLabel,
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isHighlighted ? AppColors.primaryPurple : AppColors.cardBorder,
          width: isHighlighted ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PlayerProfileAvatarLink(
                userId: player.id,
                name: player.name,
                handle: player.handle.isEmpty ? player.name : player.handle,
                avatarUrl: player.avatarUrl ?? '',
                statusLabel: player.statusLabel,
                statusColor: player.statusColor,
                child: UserAvatar(
                  imageUrl: player.avatarUrl,
                  size: 46,
                  statusColor: player.statusColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitleParts.join(' · '),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (player.fit != null) ...[
                const SizedBox(width: 6),
                Text(
                  '${player.fit}% fit',
                  style: const TextStyle(
                    color: AppColors.statusOnline,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(
                label: player.statusLabel,
                dotColor: player.statusColor,
                backgroundColor: AppColors.surfaceLight,
              ),
              _gameBadges(),
              if (player.abandonedCount > 0)
                Tooltip(
                  message: 'Matches this player abandoned',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.exit_to_app_rounded,
                          color: AppColors.errorRed, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        '${player.abandonedCount} abandoned',
                        style: const TextStyle(color: AppColors.errorRed, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _actions(context),
        ],
      ),
    );
  }
}
