// Cartão detalhado de um jogador (jogos, distância, ações).
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import 'player_profile_avatar_link.dart';
import 'shared_widgets.dart';

class GameBadgeData {
  final IconData icon;
  final Color color;

  const GameBadgeData(this.icon, this.color);
}

class DetailedPlayerCard extends StatelessWidget {
  final String name;
  final String handleAndDistance;
  final String avatarUrl;
  final String statusLabel;
  final Color statusColor;
  final String bio;
  final List<GameBadgeData> gameBadges;
  final bool isHighlighted;

  const DetailedPlayerCard({
    super.key,
    required this.name,
    required this.handleAndDistance,
    required this.avatarUrl,
    required this.statusLabel,
    required this.statusColor,
    required this.bio,
    required this.gameBadges,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isHighlighted
              ? AppColors.primaryPurple.withValues(alpha: 0.7)
              : AppColors.cardBorder,
          width: isHighlighted ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PlayerProfileAvatarLink(
                name: name,
                handle: handleAndDistance,
                avatarUrl: avatarUrl,
                statusLabel: statusLabel,
                statusColor: statusColor,
                bio: bio,
                child: UserAvatar(imageUrl: avatarUrl, size: 46, statusColor: statusColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      handleAndDistance,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: statusLabel,
                dotColor: statusColor,
                backgroundColor: statusColor.withValues(alpha: 0.16),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(bio, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5, height: 1.35)),
          const SizedBox(height: 12),
          Row(
            children: gameBadges.map((b) => Container(
              width: 32,
              height: 32,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: b.color.withValues(alpha: 0.14),
                shape: BoxShape.circle,
                border: Border.all(color: b.color.withValues(alpha: 0.45)),
              ),
              child: Icon(b.icon, color: b.color, size: 16),
            )).toList(),
          ),
        ],
      ),
    );
  }
}