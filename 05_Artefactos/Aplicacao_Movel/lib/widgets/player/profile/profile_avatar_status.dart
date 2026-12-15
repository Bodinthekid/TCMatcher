// Avatar com o indicador de presença (online / disponível / offline).
import 'dart:io';
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../shared/photo_viewer.dart';

export 'profile_handle_status_row.dart';

class ProfileAvatarStatus extends StatelessWidget {
  final String avatarUrl;
  final Color statusColor;
  final bool isEditable;
  final VoidCallback? onAvatarTap;

  /// Nome mostrado no topo do visualizador da foto.
  final String? displayName;

  const ProfileAvatarStatus({
    super.key,
    required this.avatarUrl,
    required this.statusColor,
    this.isEditable = false,
    this.onAvatarTap,
    this.displayName,
  });

  /// Tocar na foto: abre-a em ecrã inteiro. Sem foto, no próprio perfil, abre
  /// a edição (para adicionar uma).
  void _handleTap(BuildContext context) {
    if (photoProviderFor(avatarUrl) != null) {
      showPhotoViewer(context, imageUrl: avatarUrl, title: displayName);
    } else if (isEditable) {
      onAvatarTap?.call();
    }
  }

  static const double _size = 78;

  Widget _placeholder() => Container(
        width: _size,
        height: _size,
        decoration: const BoxDecoration(
          color: AppColors.surfaceLight,
          shape: BoxShape.circle,
        ),
      );

  Widget _buildAvatar() {
    final cleanUrl = avatarUrl.trim();
    if (cleanUrl.isEmpty) return _placeholder();

    if (cleanUrl.startsWith('http://') || cleanUrl.startsWith('https://')) {
      return ClipOval(
        child: Image.network(
          cleanUrl,
          width: _size,
          height: _size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _placeholder(),
        ),
      );
    }

    final file = File(cleanUrl);
    if (file.existsSync()) {
      return CircleAvatar(
        radius: _size / 2,
        backgroundColor: AppColors.surfaceLight,
        backgroundImage: FileImage(file),
      );
    }

    return _placeholder();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GestureDetector(
          onTap: () => _handleTap(context),
          child: _buildAvatar(),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: statusColor,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.background,
                width: 3,
              ),
            ),
          ),
        ),
      ],
    );
  }
}