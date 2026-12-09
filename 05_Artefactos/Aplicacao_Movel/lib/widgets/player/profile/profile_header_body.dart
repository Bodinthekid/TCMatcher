import 'package:flutter/material.dart';
import '../../../models/player/connection_models.dart';
import '../../../theme/app_colors.dart';
import 'profile_action_buttons.dart';
import 'profile_avatar_status.dart';
import 'profile_handle_status_row.dart';
import 'profile_user_stats.dart';

/// Corpo principal do cabeçalho do perfil: reúne avatar, estado, nome,
/// contador clicável de `Connections`, handle, bio e botões de ação.
class ProfileHeaderBody extends StatelessWidget {
  final String name;
  final String handle;
  final String avatarUrl;
  final String bio;
  final String statusLabel;
  final Color statusColor;
  final Color statusBg;
  final int connectionsCount;
  final bool isEditable;
  final VoidCallback onEditProfile;
  final VoidCallback onChangeStatus;
  final VoidCallback? onConnectionsTap;
  final VoidCallback? onConnect;
  final VoidCallback? onMessage;
  final ConnectionRelationStatus relationStatus;
  final bool isConnectionSubmitting;

  const ProfileHeaderBody({
    super.key,
    required this.name,
    required this.handle,
    required this.avatarUrl,
    required this.bio,
    required this.statusLabel,
    required this.statusColor,
    required this.statusBg,
    required this.connectionsCount,
    required this.isEditable,
    required this.onEditProfile,
    required this.onChangeStatus,
    this.onConnectionsTap,
    this.onConnect,
    this.onMessage,
    this.relationStatus = ConnectionRelationStatus.none,
    this.isConnectionSubmitting = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Linha superior com avatar/status à esquerda e estatísticas à direita.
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
            Expanded(
              child: ProfileUserStats(
                name: name,
                connectionsCount: connectionsCount,
                onConnectionsTap: onConnectionsTap,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        // Linha com o `@username` e o badge de disponibilidade.
        ProfileHandleStatusRow(
          handle: handle,
          statusLabel: statusLabel,
          statusColor: statusColor,
          statusBackground: statusBg,
          isEditable: isEditable,
          onStatusTap: onChangeStatus,
        ),
        const SizedBox(height: 8),
        // Biografia curta do jogador.
        Text(
          bio,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13.5,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 16),
        // Ações do perfil próprio (editar/status) ou de outro jogador (conectar/mensagem).
        ProfileActionButtons(
          isEditable: isEditable,
          onEditProfile: onEditProfile,
          onChangeStatus: onChangeStatus,
          onConnect: onConnect ?? () {},
          onMessage: onMessage ?? () {},
          relationStatus: relationStatus,
          isSubmitting: isConnectionSubmitting,
        ),
      ],
    );
  }
}