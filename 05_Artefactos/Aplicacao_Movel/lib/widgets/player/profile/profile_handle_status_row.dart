// Linha com o @ do jogador e o estado de presença.
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class ProfileHandleStatusRow extends StatelessWidget {
  final String handle;
  final String statusLabel;
  final Color statusColor;
  final Color statusBackground;
  final bool isEditable;
  final VoidCallback? onStatusTap;

  const ProfileHandleStatusRow({
    super.key,
    required this.handle,
    required this.statusLabel,
    required this.statusColor,
    required this.statusBackground,
    this.isEditable = false,
    this.onStatusTap,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      handle,
      style: const TextStyle(
        color: AppColors.accentCyan,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}