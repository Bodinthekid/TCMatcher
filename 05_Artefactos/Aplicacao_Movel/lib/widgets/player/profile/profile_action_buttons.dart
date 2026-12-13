// Botões do perfil de outro jogador (conectar, mensagem, desafiar).
import 'package:flutter/material.dart';
import '../../../models/player/connection_models.dart';
import '../../../theme/app_colors.dart';

class ProfileActionButtons extends StatelessWidget {
  final bool isEditable;
  final VoidCallback onEditProfile;
  final VoidCallback onChangeStatus;
  final VoidCallback onConnect;
  final VoidCallback onMessage;
  final ConnectionRelationStatus relationStatus;
  final bool isSubmitting;

  const ProfileActionButtons({
    super.key,
    required this.isEditable,
    required this.onEditProfile,
    required this.onChangeStatus,
    required this.onConnect,
    required this.onMessage,
    this.relationStatus = ConnectionRelationStatus.none,
    this.isSubmitting = false,
  });

  String get _connectLabel => switch (relationStatus) {
        ConnectionRelationStatus.accepted => 'Connected',
        ConnectionRelationStatus.pendingSent => 'Request Sent',
        ConnectionRelationStatus.pendingReceived => 'Respond',
        ConnectionRelationStatus.none => 'Connect',
      };

  bool get _isSecondaryStyle =>
      relationStatus == ConnectionRelationStatus.accepted ||
      relationStatus == ConnectionRelationStatus.pendingSent;

  @override
  Widget build(BuildContext context) {
    if (isEditable) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: onEditProfile,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: AppColors.cardBorder),
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Edit Profile', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton(
              onPressed: onChangeStatus,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.accentCyan,
                side: const BorderSide(color: AppColors.cardBorder),
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Status', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: isSubmitting ? null : onConnect,
            style: ElevatedButton.styleFrom(
              backgroundColor: _isSecondaryStyle ? AppColors.primaryPurpleDark : AppColors.accentCyan,
              foregroundColor: _isSecondaryStyle ? Colors.white : Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: isSubmitting
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_connectLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton(
            onPressed: onMessage,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: AppColors.cardBorder),
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Message', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }
}