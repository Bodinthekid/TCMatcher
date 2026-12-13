// Cartão compacto de um jogador.
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import 'player_profile_avatar_link.dart';
import 'shared_widgets.dart';

class CompactPlayerCard extends StatelessWidget {
  final String name;
  final String subtitle;
  final String avatarUrl;
  final Color statusColor;
  final IconData gameIcon;
  final Color gameColor;
  final bool isHighlighted;

  const CompactPlayerCard({
    super.key,
    required this.name,
    required this.subtitle,
    required this.avatarUrl,
    required this.statusColor,
    required this.gameIcon,
    required this.gameColor,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isHighlighted
              ? AppColors.primaryPurple.withValues(alpha: 0.7)
              : AppColors.cardBorder,
          width: isHighlighted ? 1.4 : 1,
        ),
      ),
      child: Row(
        children: [
          PlayerProfileAvatarLink(
            name: name,
            handle: name.toLowerCase().replaceAll(' ', ''),
            avatarUrl: avatarUrl,
            statusColor: statusColor,
            child: UserAvatar(
              imageUrl: avatarUrl,
              size: 44,
              statusColor: statusColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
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
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: gameColor.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(color: gameColor.withValues(alpha: 0.45)),
            ),
            child: Icon(gameIcon, color: gameColor, size: 18),
          ),
        ],
      ),
    );
  }
}