import 'dart:io';
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../shared/shared_widgets.dart';

export 'profile_handle_status_row.dart';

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

  Widget _placeholder(double radius) => CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFF282254),
        child: const Icon(Icons.person, size: 40, color: Colors.white70),
      );

  Widget _buildAvatarWidget() {
    const double size = 78;
    const double radius = size / 2;
    final cleanUrl = avatarUrl.trim();
    if (cleanUrl.isEmpty) return _placeholder(radius);
    if (cleanUrl.startsWith('http://') || cleanUrl.startsWith('https://')) {
      return UserAvatar(imageUrl: cleanUrl, size: size, statusColor: statusColor);
    }
    final file = File(cleanUrl);
    if (file.existsSync()) {
      return CircleAvatar(radius: radius, backgroundColor: const Color(0xFF282254), backgroundImage: FileImage(file));
    }
    return _placeholder(radius);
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
              right: 0, bottom: 0,
              child: CircleAvatar(
                radius: 12,
                backgroundColor: AppColors.primaryPurple,
                child: Icon(Icons.add, color: Colors.white, size: 16),
              ),
            ),
        ],
      ),
    );
  }
}
