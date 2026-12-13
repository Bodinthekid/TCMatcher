// Uma mensagem numa conversa de DM (balão à esquerda ou à direita).
import 'package:flutter/material.dart';
import '../../../models/player/player_community_models.dart';
import '../../../services/shared/avatar_services.dart';
import '../../../theme/app_colors.dart';
import '../../shared/player_profile_avatar_link.dart';

class DmMessageRow extends StatelessWidget {
  final DirectMessageItem item;

  const DmMessageRow({super.key, required this.item});

  Widget _buildAvatar() {
    final placeholder = Container(
      width: 38,
      height: 38,
      color: AppColors.surfaceLight,
      child: const Icon(Icons.person, color: AppColors.textMuted, size: 20),
    );
    final resolvedUrl = AvatarService.resolveAvatarUrl(item.senderAvatar);
    final avatar = ClipOval(
      child: resolvedUrl == null
          ? placeholder
          : Image.network(
              resolvedUrl,
              width: 38,
              height: 38,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );

    if (item.isMe) return avatar;

    return PlayerProfileAvatarLink(
      name: item.senderName,
      handle: item.senderName.toLowerCase().replaceAll(' ', ''),
      avatarUrl: item.senderAvatar,
      child: avatar,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAvatar(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      item.senderName,
                      style: TextStyle(
                        color: item.isMe ? AppColors.accentCyan : Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      item.timestamp,
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.text,
                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 13.8, height: 1.38),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}