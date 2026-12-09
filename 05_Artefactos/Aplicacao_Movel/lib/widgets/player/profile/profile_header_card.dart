import 'package:flutter/material.dart';
import '../../../controllers/player/profile_header_controller.dart';
import '../../../screens/player/edit_profile_screen.dart';
import '../../../theme/app_colors.dart';
import 'profile_favorite_games.dart';
import 'profile_header_body.dart';
import 'profile_status_sheet.dart';

class ProfileHeaderCard extends StatefulWidget {
  static String get savedAvatar => ProfileHeaderController.savedAvatar;
  static set savedAvatar(String v) => ProfileHeaderController.savedAvatar = v;
  static StatusOption get savedStatus => ProfileHeaderController.savedStatus;
  static set savedStatus(StatusOption v) => ProfileHeaderController.savedStatus = v;

  final String name;
  final String handleAndLocation;
  final String avatarUrl;
  final String statusLabel;
  final Color statusColor;
  final String bio;
  final int followers;
  final int following;
  final bool isEditable;
  final VoidCallback? onProfileUpdated;

  const ProfileHeaderCard({
    super.key,
    this.name = 'Player',
    this.handleAndLocation = '@player',
    this.avatarUrl = '',
    this.statusLabel = 'Available to Play',
    this.statusColor = AppColors.statusAvailable,
    this.bio = 'Competitive Standard player & casual Commander enthusiast.',
    this.followers = 128,
    this.following = 94,
    this.isEditable = true,
    this.onProfileUpdated,
  });

  @override
  State<ProfileHeaderCard> createState() => _ProfileHeaderCardState();
}

class _ProfileHeaderCardState extends State<ProfileHeaderCard> {
  late final _controller = ProfileHeaderController(
    name: widget.name, handleAndLocation: widget.handleAndLocation,
    avatarUrl: widget.avatarUrl, bio: widget.bio, isEditable: widget.isEditable,
  );

  @override
  void didUpdateWidget(covariant ProfileHeaderCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.syncFromProps(
      newName: widget.name, newHandleAndLocation: widget.handleAndLocation,
      newBio: widget.bio, newAvatarUrl: widget.avatarUrl,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _statusLabel => widget.isEditable ? ProfileHeaderController.savedStatus.label : widget.statusLabel;
  Color get _statusColor => widget.isEditable ? ProfileHeaderController.savedStatus.color : widget.statusColor;
  Color get _statusBg => widget.isEditable ? ProfileHeaderController.savedStatus.bg : const Color(0xFF282254);

  void _changeStatus() =>
      showProfileStatusSheet(context: context, currentLabel: _statusLabel, onSelect: _controller.selectStatus);

  Future<void> _editProfile() async {
    final result = await Navigator.push<EditProfileResult>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          initialName: _controller.name, initialUsername: _controller.handle.replaceFirst('@', ''),
          initialBio: _controller.bio, initialAvatarUrl: _controller.avatar,
          initialFavoriteGameIds: {...ProfileFavoriteGames.selectedGameIds.value},
        ),
      ),
    );
    if (result == null || !mounted) return;
    _controller.applyEditResult(result);
    widget.onProfileUpdated?.call();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _controller,
        builder: (_, _) => ProfileHeaderBody(
          name: _controller.name, handle: _controller.handle, avatarUrl: _controller.avatar,
          bio: _controller.bio, statusLabel: _statusLabel, statusColor: _statusColor,
          statusBg: _statusBg, followers: widget.followers, following: widget.following,
          isEditable: widget.isEditable, onEditProfile: _editProfile, onChangeStatus: _changeStatus,
        ),
      );
}
