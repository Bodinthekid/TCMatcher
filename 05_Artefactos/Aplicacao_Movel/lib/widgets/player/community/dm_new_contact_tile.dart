// Linha de um contacto para começar uma nova DM.
import 'package:flutter/material.dart';
import '../../../services/shared/avatar_services.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/community/community_presence_resolver.dart';

class DmNewContactTile extends StatelessWidget {
  final Map<String, dynamic> contact;
  final VoidCallback onTap;

  const DmNewContactTile({
    super.key,
    required this.contact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final presence = CommunityPresenceResolver.resolveFromMap(contact);
    final name =
        (contact['name'] ?? contact['player_name'] ?? 'Player').toString().trim();
    final rawUsername = (contact['username'] ?? '').toString().trim();
    final handle = rawUsername.isEmpty
        ? ''
        : (rawUsername.startsWith('@') ? rawUsername : '@$rawUsername');
    final avatar = AvatarService.resolveAvatarUrl(
      (contact['avatar_url'] ?? contact['avatarUrl'])?.toString(),
    );

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Stack(
        clipBehavior: Clip.none,
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.surfaceLight,
            backgroundImage: avatar != null ? NetworkImage(avatar) : null,
            onBackgroundImageError: avatar != null ? (_, _) {} : null,
            child: avatar == null
                ? Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                : null,
          ),
          Positioned(
            right: -1,
            bottom: -1,
            child: Container(
              width: 13,
              height: 13,
              decoration: BoxDecoration(
                color: presence.color,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surface, width: 2),
              ),
            ),
          ),
        ],
      ),
      title: Text(
        name.isEmpty ? 'Player' : name,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        handle.isEmpty ? presence.label : '$handle · ${presence.label}',
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
        ),
      ),
      trailing: const Icon(
        Icons.chat_bubble_outline_rounded,
        color: AppColors.accentCyan,
        size: 20,
      ),
      onTap: onTap,
    );
  }
}