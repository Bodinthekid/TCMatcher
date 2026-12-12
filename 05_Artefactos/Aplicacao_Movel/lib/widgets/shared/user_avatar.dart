import 'package:flutter/material.dart';
import '../../services/shared/avatar_services.dart';
import '../../theme/app_colors.dart';

class UserAvatar extends StatelessWidget {
  final String? imageUrl;
  final double size;
  final Color statusColor;

  const UserAvatar({
    super.key,
    required this.imageUrl,
    required this.size,
    required this.statusColor,
  });

  Widget _placeholder() => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surfaceLight,
        ),
        child: Icon(
          Icons.person,
          color: AppColors.textMuted,
          size: size * 0.55,
        ),
      );

  @override
  Widget build(BuildContext context) {
    // URL vazia/inválida (ex.: '' -> file:///) cai no placeholder em vez de
    // gerar erro no NetworkImage.
    final resolvedUrl = AvatarService.resolveAvatarUrl(imageUrl);

    return Stack(
      children: [
        resolvedUrl == null
            ? _placeholder()
            : ClipOval(
                child: Image.network(
                  resolvedUrl,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _placeholder(),
                ),
              ),
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: size * 0.28,
            height: size * 0.28,
            decoration: BoxDecoration(
              color: statusColor,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.background, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}
