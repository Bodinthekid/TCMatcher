// Avatar da loja sobreposto ao banner.
import 'dart:io';
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class StoreBannerAvatar extends StatelessWidget {
  final String avatarUrl;
  final double size;
  final double ring;
  final bool isEditable;
  final VoidCallback onTap;

  const StoreBannerAvatar({
    super.key,
    required this.avatarUrl,
    required this.size,
    required this.ring,
    required this.isEditable,
    required this.onTap,
  });

  Widget _fallback() => Container(
        color: AppColors.surfaceLight,
        child: const Icon(
          Icons.storefront_rounded,
          color: AppColors.accentCyan,
          size: 36,
        ),
      );

  Widget _buildAvatarImage() {
    final clean = avatarUrl.trim();
    if (clean.isEmpty) return _fallback();
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return Image.network(
        clean,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallback(),
      );
    }
    final file = File(clean);
    if (file.existsSync()) {
      return Image.file(
        file,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallback(),
      );
    }
    return _fallback();
  }

  @override
  Widget build(BuildContext context) {
    final totalSize = size + (ring * 2);

    return GestureDetector(
      onTap: isEditable ? onTap : null,
      child: Container(
        width: totalSize,
        height: totalSize,
        padding: EdgeInsets.all(ring),
        decoration: const BoxDecoration(
          color: AppColors.background,
          shape: BoxShape.circle,
        ),
        child: ClipOval(child: _buildAvatarImage()),
      ),
    );
  }
}
