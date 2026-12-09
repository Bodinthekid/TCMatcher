import 'package:flutter/material.dart';
import '../../../models/player/connection_models.dart';
import '../../../theme/app_colors.dart';

/// Botões de ação exibidos abaixo da bio no perfil:
/// - Quando `isEditable == true`: editar perfil e alterar estado de disponibilidade.
/// - Quando `isEditable == false`: conectar/gerir ligação e enviar mensagem.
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

  // Define o texto do botão de conexão conforme o estado atual da relação.
  String get _connectLabel {
    switch (relationStatus) {
      case ConnectionRelationStatus.accepted:
        return 'Connected';
      case ConnectionRelationStatus.pendingSent:
        return 'Pending';
      case ConnectionRelationStatus.pendingReceived:
        return 'Respond';
      case ConnectionRelationStatus.none:
        return 'Connect';
    }
  }

  @override
  Widget build(BuildContext context) {
    // Modo do próprio perfil: edição e estado.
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
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Edit Profile',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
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
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Status',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      );
    }

    // Modo de visualização do perfil de outro jogador: ligar e mensagem.
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            // Bloqueia múltiplos toques enquanto o pedido está em curso.
            onPressed: isSubmitting ? null : onConnect,
            style: ElevatedButton.styleFrom(
              backgroundColor: relationStatus == ConnectionRelationStatus.accepted
                  ? const Color(0xFF282254)
                  : AppColors.accentCyan,
              foregroundColor: relationStatus == ConnectionRelationStatus.accepted
                  ? Colors.white
                  : Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    _connectLabel,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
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
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Message',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}