// Linhas da lista de conexões (conexão aceite e pedido pendente).
import 'package:flutter/material.dart';
import '../../../models/player/connection_models.dart';
import '../../../services/shared/avatar_services.dart';
import '../../../theme/app_colors.dart';
import '../../shared/player_profile_avatar_link.dart';

class ConnectedPlayerTile extends StatelessWidget {
  final ConnectedPlayerItem player;

  const ConnectedPlayerTile({super.key, required this.player});

  @override
  Widget build(BuildContext context) {
    final resolved = AvatarService.resolveAvatarUrl(player.avatarUrl);
    return ListTile(
      leading: PlayerProfileAvatarLink(
        userId: player.userId,
        name: player.name,
        handle: player.username,
        avatarUrl: resolved ?? '',
        bio: player.bio,
        popBeforePush: true,
        child: CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.primaryPurpleDark,
          backgroundImage: resolved != null ? NetworkImage(resolved) : null,
          child: resolved == null
              ? const Icon(Icons.person, color: Colors.white70)
              : null,
        ),
      ),
      title: Text(
        player.name,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
      ),
      subtitle: Text(
        '@${player.username}',
        style: const TextStyle(color: AppColors.accentCyan, fontSize: 13),
      ),
    );
  }
}

class PendingRequestTile extends StatelessWidget {
  final PendingConnectionRequestItem request;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  const PendingRequestTile({
    super.key,
    required this.request,
    this.onAccept,
    this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    final resolved = AvatarService.resolveAvatarUrl(request.avatarUrl);
    return ListTile(
      leading: PlayerProfileAvatarLink(
        userId: request.userId,
        name: request.name,
        handle: request.username,
        avatarUrl: resolved ?? '',
        popBeforePush: true,
        child: CircleAvatar(
          radius: 20,
          backgroundColor: AppColors.primaryPurpleDark,
          backgroundImage: resolved != null ? NetworkImage(resolved) : null,
          child: resolved == null
              ? const Icon(Icons.person, color: Colors.white70)
              : null,
        ),
      ),
      title: Text(
        request.name,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14.5),
      ),
      subtitle: Text(
        '@${request.username}',
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.check_circle_rounded, color: AppColors.accentCyan),
            onPressed: onAccept,
          ),
          IconButton(
            icon: const Icon(Icons.cancel_rounded, color: Colors.white54),
            onPressed: onDecline,
          ),
        ],
      ),
    );
  }
}