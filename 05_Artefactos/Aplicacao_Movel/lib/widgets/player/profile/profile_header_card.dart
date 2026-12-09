import 'package:flutter/material.dart';
import '../../../models/player/connection_models.dart';
import '../../../models/player/edit_profile_result.dart';
import '../../../screens/player/edit_profile_screen.dart';
import '../../../theme/app_colors.dart';
import 'profile_avatar_status.dart';
import 'profile_favorite_games.dart';
import 'profile_header_body.dart';
import 'profile_status_sheet.dart';

/// Cartão superior do perfil: gere os estados locais editáveis (nome, handle,
/// bio, avatar e status) e repassa os dados de conexões para o `ProfileHeaderBody`.
class ProfileHeaderCard extends StatefulWidget {
  // Mantido por compatibilidade caso algum widget externo ainda leia o avatar atual.
  static String savedAvatar = 'https://i.pravatar.cc/150?img=47';
  static StatusOption savedStatus = kStatusOptions[1];

  final String name;
  final String handleAndLocation;
  final String avatarUrl;
  final String statusLabel;
  final Color statusColor;
  final String bio;
  final int connectionsCount;
  final bool isEditable;

  /// Disparado depois de o perfil próprio ser editado e guardado com sucesso.
  final VoidCallback? onProfileUpdated;

  /// Disparado quando o utilizador toca no contador de `Connections`.
  final VoidCallback? onConnectionsTap;

  /// Disparado quando o utilizador toca no botão de conexão no perfil de outro jogador.
  final VoidCallback? onConnect;

  /// Disparado quando o utilizador toca no botão de mensagem no perfil de outro jogador.
  final VoidCallback? onMessage;

  /// Estado atual da ligação com o jogador visualizado.
  final ConnectionRelationStatus relationStatus;

  /// Indica se existe uma ação de conexão em curso para bloquear cliques repetidos.
  final bool isConnectionSubmitting;

  const ProfileHeaderCard({
    super.key,
    this.name = 'Maya Chen',
    this.handleAndLocation = '@mayacards',
    this.avatarUrl = 'https://i.pravatar.cc/150?img=47',
    this.statusLabel = 'Available to Play',
    this.statusColor = AppColors.statusAvailable,
    this.bio = 'Competitive Standard player & casual Commander enthusiast.',
    this.connectionsCount = 0,
    this.isEditable = true,
    this.onProfileUpdated,
    this.onConnectionsTap,
    this.onConnect,
    this.onMessage,
    this.relationStatus = ConnectionRelationStatus.none,
    this.isConnectionSubmitting = false,
  });

  @override
  State<ProfileHeaderCard> createState() => _ProfileHeaderCardState();
}

class _ProfileHeaderCardState extends State<ProfileHeaderCard> {
  late String _name = widget.name;
  late String _handle = _extractHandle(widget.handleAndLocation);
  late String _bio = widget.bio;
  late String _avatar = widget.avatarUrl;

  // Extrai apenas o `@handle` antes do separador ` · `, se existir.
  static String _extractHandle(String rawHandle) {
    final firstPart = rawHandle.split(' · ').first.trim();
    return firstPart.isNotEmpty ? firstPart : '@player';
  }

  String get _statusLabel =>
      widget.isEditable ? ProfileHeaderCard.savedStatus.label : widget.statusLabel;

  Color get _statusColor =>
      widget.isEditable ? ProfileHeaderCard.savedStatus.color : widget.statusColor;

  Color get _statusBackground =>
      widget.isEditable ? ProfileHeaderCard.savedStatus.bg : const Color(0xFF282254);

  @override
  void initState() {
    super.initState();
    // Sincroniza o avatar estático quando abre o perfil próprio.
    if (widget.isEditable) {
      ProfileHeaderCard.savedAvatar = _avatar;
    }
  }

  @override
  void didUpdateWidget(covariant ProfileHeaderCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Atualiza os campos locais quando chegam dados novos da API/controlador.
    if (oldWidget.name != widget.name) {
      _name = widget.name;
    }
    if (oldWidget.handleAndLocation != widget.handleAndLocation) {
      _handle = _extractHandle(widget.handleAndLocation);
    }
    if (oldWidget.bio != widget.bio) {
      _bio = widget.bio;
    }
    if (oldWidget.avatarUrl != widget.avatarUrl) {
      _avatar = widget.avatarUrl;
      if (widget.isEditable) {
        ProfileHeaderCard.savedAvatar = _avatar;
      }
    }
  }

  // Abre a bottom sheet de seleção de estado de disponibilidade.
  void _changeStatus() {
    showProfileStatusSheet(
      context: context,
      currentLabel: _statusLabel,
      onSelect: (opt) => setState(() => ProfileHeaderCard.savedStatus = opt),
    );
  }

  // Navega para o ecrã de edição de perfil e aplica o resultado ao regressar.
  Future<void> _editProfile() async {
    final result = await Navigator.push<EditProfileResult>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          initialName: _name,
          initialUsername: _handle.replaceFirst('@', ''),
          initialBio: _bio,
          initialAvatarUrl: _avatar,
          initialFavoriteGameIds: {
            ...ProfileFavoriteGames.selectedGameIds.value,
          },
        ),
      ),
    );

    if (result == null || !mounted) return;

    ProfileFavoriteGames.selectedGameIds.value = {...result.favoriteGameIds};
    setState(() {
      _name = result.name;
      _handle = '@${result.username}';
      _bio = result.bio;
      _avatar = result.avatarUrl;
      ProfileHeaderCard.savedAvatar = result.avatarUrl;
    });

    // Notifica o ecrã pai para recarregar os dados atualizados do backend.
    widget.onProfileUpdated?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: ProfileHeaderBody(
        name: _name,
        handle: _handle,
        avatarUrl: _avatar,
        bio: _bio,
        statusLabel: _statusLabel,
        statusColor: _statusColor,
        statusBg: _statusBackground,
        connectionsCount: widget.connectionsCount,
        isEditable: widget.isEditable,
        onEditProfile: _editProfile,
        onChangeStatus: _changeStatus,
        onConnectionsTap: widget.onConnectionsTap,
        onConnect: widget.onConnect,
        onMessage: widget.onMessage,
        relationStatus: widget.relationStatus,
        isConnectionSubmitting: widget.isConnectionSubmitting,
      ),
    );
  }
}