import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import 'profile_action_buttons.dart';
import 'profile_avatar_status.dart';
import 'profile_user_stats.dart';

class ProfileHeaderBody extends StatelessWidget {
  final String name;
  final String handle;
  final String avatarUrl;
  final String bio;
  final String statusLabel;
  final Color statusColor;
  final Color statusBg;
  final int followers;
  final int following;
  final bool isEditable;
  final VoidCallback onEditProfile;
  final VoidCallback onChangeStatus;

  const ProfileHeaderBody({
    super.key,
    required this.name,
    required this.handle,
    required this.avatarUrl,
    required this.bio,
    required this.statusLabel,
    required this.statusColor,
    required this.statusBg,
    required this.followers,
    required this.following,
    required this.isEditable,
    required this.onEditProfile,
    required this.onChangeStatus,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProfileAvatarStatus(
              avatarUrl: avatarUrl,
              statusColor: statusColor,
              isEditable: isEditable,
              onAvatarTap: onEditProfile,
            ),
            const SizedBox(width: 24),
            Expanded(child: ProfileUserStats(name: name, followers: followers, following: following)),
          ],
        ),
        const SizedBox(height: 14),
        ProfileHandleStatusRow(
          handle: handle,
          statusLabel: statusLabel,
          statusColor: statusColor,
          statusBackground: statusBg,
          isEditable: isEditable,
          onStatusTap: onChangeStatus,
        ),
        const SizedBox(height: 8),
        Text(bio, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5, height: 1.35)),
        const SizedBox(height: 16),
        ProfileActionButtons(
          isEditable: isEditable,
          onEditProfile: onEditProfile,
          onChangeStatus: onChangeStatus,
          onConnect: () {},
          onMessage: () {},
        ),
      ],
    );
  }
}
