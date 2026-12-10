import 'package:flutter/material.dart';
import '../../../controllers/player/profile_header_controller.dart';
import '../../../models/player/connection_models.dart';
import '../../../screens/player/edit_profile_screen.dart';
import '../../../theme/app_colors.dart';
import 'profile_favorite_games.dart';
import 'profile_header_body.dart';
import 'profile_status_sheet.dart';

class ProfileHeaderCard extends StatefulWidget {
  static String get savedAvatar => ProfileHeaderController.savedAvatar;
  static StatusOption get savedStatus => ProfileHeaderController.savedStatus;

  final String name;
  final String handleAndLocation;
  final String avatarUrl;
  final String statusLabel;
  final Color statusColor;
  final String bio;
  final int connectionsCount;
  final bool isEditable;
  final VoidCallback? onProfileUpdated;
  final VoidCallback? onConnectionsTap;
  final VoidCallback? onConnect;
  final VoidCallback? onMessage;
  final ConnectionRelationStatus relationStatus;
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
  late final _controller = ProfileHeaderController(
    name: widget.name,
    handleAndLocation: widget.handleAndLocation,
    avatarUrl: widget.avatarUrl,
    bio: widget.bio,
    isEditable: widget.isEditable,
  );

  @override
  void didUpdateWidget(covariant ProfileHeaderCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.syncFromProps(
      newName: widget.name,
      newHandleAndLocation: widget.handleAndLocation,
      newBio: widget.bio,
      newAvatarUrl: widget.avatarUrl,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _changeStatus() => showProfileStatusSheet(
        context: context,
        currentLabel: ProfileHeaderController.savedStatus.label,
        onSelect: _controller.selectStatus,
      );

  Future<void> _editProfile() async {
    final result = await Navigator.push<EditProfileResult>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          initialName: _controller.name,
          initialUsername: _controller.handle.replaceFirst('@', ''),
          initialBio: _controller.bio,
          initialAvatarUrl: _controller.avatar,
          initialFavoriteGameIds: {...ProfileFavoriteGames.selectedGameIds.value},
        ),
      ),
    );
    if (result == null || !mounted) return;
    _controller.applyEditResult(result);
    widget.onProfileUpdated?.call();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) {
        final status = ProfileHeaderController.savedStatus;
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: ProfileHeaderBody(
            name: _controller.name,
            handle: _controller.handle,
            avatarUrl: _controller.avatar,
            bio: _controller.bio,
            statusLabel: widget.isEditable ? status.label : widget.statusLabel,
            statusColor: widget.isEditable ? status.color : widget.statusColor,
            statusBg: widget.isEditable ? status.bg : const Color(0xFF282254),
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
      },
    );
  }
}