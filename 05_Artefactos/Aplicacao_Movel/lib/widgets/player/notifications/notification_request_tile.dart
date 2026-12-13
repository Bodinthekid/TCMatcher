// Linha de um pedido de conexão com botões aceitar/recusar.
import 'package:flutter/material.dart';
import '../../../models/player/connection_models.dart';
import '../../../screens/player/profile_screen.dart';
import '../../../services/shared/avatar_services.dart';
import '../../../theme/app_colors.dart';

class NotificationRequestTile extends StatelessWidget {
  final PendingConnectionRequestItem request;
  final bool isSubmitting;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const NotificationRequestTile({
    super.key,
    required this.request,
    required this.isSubmitting,
    required this.onAccept,
    required this.onDecline,
  });

  void _openProfile(BuildContext context, String resolvedAvatar) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          userId: request.userId,
          name: request.name,
          handleAndLocation: '@${request.username}',
          avatarUrl: resolvedAvatar,
          showBackButton: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resolvedAvatar = AvatarService.resolveAvatarUrl(request.avatarUrl) ??
        'https://ui-avatars.com/api/?name=${Uri.encodeComponent(request.name)}';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _openProfile(context, resolvedAvatar),
            child: CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.surfaceLight,
              backgroundImage: NetworkImage(resolvedAvatar),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: () => _openProfile(context, resolvedAvatar),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '@${request.username} wants to connect',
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
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 32,
            child: ElevatedButton(
              onPressed: isSubmitting ? null : onAccept,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryPurple,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Accept', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            onPressed: isSubmitting ? null : onDecline,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary, size: 18),
          ),
        ],
      ),
    );
  }
}