import 'package:flutter/material.dart';
import '../../../controllers/player/match_controller.dart';
import '../../../controllers/player/matchmaking_controller.dart';
import '../../../models/player/matchmaking_models.dart';
import '../../../models/player/nearby_player_model.dart';
import '../../../theme/app_colors.dart';
import '../../shared/open_direct_message.dart';
import '../matchmaking/challenge_sheet.dart';

/// Botões compactos "Message" e "Challenge" de um jogador da lista Nearby Players.
/// O desafio usa a mesma folha e as mesmas regras do matchmaking.
class NearbyPlayerActions extends StatelessWidget {
  final NearbyPlayerModel player;

  const NearbyPlayerActions({super.key, required this.player});

  /// Id do jogo a partir do texto enviado pelo servidor ('magic', 'Pokémon', ...).
  static int? _gameIdFrom(String raw) {
    final g = raw.toLowerCase();
    if (g.contains('magic') || g == 'mtg') return 1;
    if (g.contains('pok')) return 2;
    if (g.contains('one piece') || g.contains('one_piece')) return 3;
    if (g.contains('yu')) return 4;
    return null;
  }

  MatchmakingPlayer _asMatchmakingPlayer() => MatchmakingPlayer(
        id: player.userId,
        name: player.name,
        username: null,
        avatarUrl: player.avatarUrl,
        presenceStatusId: player.isReady ? 2 : 1,
        presenceLabel: player.isReady ? 'Available to Play' : 'Online',
        playStyle: 'casual',
        games: const [],
        isConnection: false,
        inMatch: false,
      );

  /// Mensagem curta quando já existe uma partida/convite com este jogador.
  String? _blockedReason(MatchController matches) {
    switch (matches.relationWith(player.userId)) {
      case PlayerMatchRelation.inviteSent:
        return 'You already challenged ${player.name}. Waiting for an answer.';
      case PlayerMatchRelation.inviteReceived:
        return '${player.name} challenged you. Open the Matches tab to respond.';
      case PlayerMatchRelation.scheduled:
        return 'You already have a match scheduled with ${player.name}.';
      case PlayerMatchRelation.playing:
        return 'You are playing with ${player.name} right now.';
      case PlayerMatchRelation.atTable:
        return '${player.name} is already at your table.';
      case PlayerMatchRelation.none:
        return matches.isPlayingNow ? 'Finish your current match first.' : null;
    }
  }

  Future<void> _challenge(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final matches = MatchController.instance;
    final blocked = _blockedReason(matches);
    if (blocked != null) {
      messenger.showSnackBar(SnackBar(content: Text(blocked)));
      return;
    }

    final mm = MatchmakingController.instance;
    await mm.loadFormats();
    final prefs = mm.preferences;
    final gameId = _gameIdFrom(player.game) ?? prefs.gameId;
    final formats = mm.formatsForGame(gameId);
    if (formats.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not load the game formats. Try again.')),
      );
      return;
    }
    if (!context.mounted) return;

    final sent = await showChallengeSheet(
      context: context,
      players: [_asMatchmakingPlayer()],
      formats: formats,
      initialFormatId: gameId == prefs.gameId ? prefs.formatId : null,
      initialStyle: prefs.playStyle,
      initialStartTime: prefs.startTime,
      origin: 'CHALLENGE',
    );
    if (sent == true) {
      messenger.showSnackBar(SnackBar(content: Text('Challenge sent to ${player.name}.')));
    }
  }

  Widget _iconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    Color color = AppColors.textSecondary,
    Color background = AppColors.surface,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        shape: const CircleBorder(side: BorderSide(color: AppColors.cardBorder)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 18, color: color),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Atualiza o ícone quando muda o estado das partidas (ex.: convite enviado)
    return ListenableBuilder(
      listenable: MatchController.instance,
      builder: (context, _) {
        final matches = MatchController.instance;
        final relation = matches.relationWith(player.userId);
        final blocked = _blockedReason(matches) != null;
        final hasInvite = relation == PlayerMatchRelation.inviteReceived;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _iconButton(
              icon: Icons.chat_bubble_outline_rounded,
              tooltip: 'Message',
              onPressed: () => openDirectMessage(
                context,
                userId: player.userId,
                name: player.name,
                avatarUrl: player.avatarUrl,
                statusColor:
                    player.isReady ? AppColors.statusAvailable : AppColors.statusOnline,
                statusLabel: player.isReady ? 'Available to Play' : 'Online',
              ),
            ),
            const SizedBox(width: 8),
            _iconButton(
              icon: hasInvite
                  ? Icons.mark_email_unread_outlined
                  : (blocked ? Icons.lock_outline_rounded : Icons.bolt_rounded),
              tooltip: hasInvite
                  ? 'Respond to invite'
                  : (blocked ? 'Already in a match with this player' : 'Challenge'),
              color: blocked && !hasInvite ? AppColors.textMuted : Colors.white,
              background: blocked && !hasInvite
                  ? AppColors.surface
                  : AppColors.primaryPurple,
              onPressed: () => _challenge(context),
            ),
          ],
        );
      },
    );
  }
}
