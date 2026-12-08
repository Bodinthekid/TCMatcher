import 'dart:io';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../shared_widgets.dart';

class ProfileAvatarStatus extends StatelessWidget {
  final String avatarUrl;
  final Color statusColor;
  final bool isEditable;
  final VoidCallback onAvatarTap;

  const ProfileAvatarStatus({
    super.key,
    required this.avatarUrl,
    required this.statusColor,
    required this.isEditable,
    required this.onAvatarTap,
  });

  Widget _buildAvatarWidget() {
    const double size = 78;
    const double radius = size / 2;
    final cleanUrl = avatarUrl.trim();

    if (cleanUrl.isEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFF282254),
        child: const Icon(
          Icons.person,
          size: 40,
          color: Colors.white70,
        ),
      );
    }

    if (cleanUrl.startsWith('http://') || cleanUrl.startsWith('https://')) {
      return UserAvatar(
        imageUrl: cleanUrl,
        size: size,
        statusColor: statusColor,
      );
    }

    final file = File(cleanUrl);
    if (file.existsSync()) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFF282254),
        backgroundImage: FileImage(file),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFF282254),
      child: const Icon(
        Icons.person,
        size: 40,
        color: Colors.white70,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isEditable ? onAvatarTap : null,
      child: Stack(
        children: [
          _buildAvatarWidget(),
          if (isEditable)
            const Positioned(
              right: 0,
              bottom: 0,
              child: CircleAvatar(
                radius: 12,
                backgroundColor: AppColors.primaryPurple,
                child: Icon(
                  Icons.add,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ProfileHandleStatusRow extends StatelessWidget {
  final String handle;
  final String statusLabel;
  final Color statusColor;
  final Color statusBackground;
  final bool isEditable;
  final VoidCallback onStatusTap;

  const ProfileHandleStatusRow({
    super.key,
    required this.handle,
    required this.statusLabel,
    required this.statusColor,
    required this.statusBackground,
    required this.isEditable,
    required this.onStatusTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            handle,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.accentCyan,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: isEditable ? onStatusTap : null,
          child: StatusBadge(
            label: statusLabel,
            dotColor: statusColor,
            backgroundColor: statusBackground,
          ),
        ),
      ],
    );
  }
}