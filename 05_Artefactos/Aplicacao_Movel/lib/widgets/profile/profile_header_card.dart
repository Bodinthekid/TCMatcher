import 'package:flutter/material.dart';
import '../../screens/edit_profile_screen.dart';
import '../../services/avatar_services.dart';
import '../../theme/app_colors.dart';
import 'profile_action_buttons.dart';
import 'profile_avatar_status.dart';
import 'profile_favorite_games.dart';
import 'profile_status_sheet.dart';
import 'profile_user_stats.dart';

class ProfileHeaderCard extends StatefulWidget {
  static String savedAvatar = '';
  static StatusOption savedStatus = kStatusOptions[1];

  final String name;
  final String handleAndLocation;
  final String avatarUrl;
  final String statusLabel;
  final Color statusColor;
  final String bio;
  final int followers;
  final int following;
  final bool isEditable;

  /// Chamado depois de o perfil ser editado e gravado com sucesso.
  /// O `ProfileScreen` usa-o para recarregar os dados do backend.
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
  late String _name = widget.name;
  late String _handle = widget.handleAndLocation.split(' · ').first;
  late String _bio = widget.bio;
  late String _avatar = _normalizeAvatar(widget.avatarUrl);

  String _normalizeAvatar(String rawAvatar) {
    final clean = rawAvatar.trim();
    if (clean.isEmpty) return '';
    return AvatarService.resolveAvatarUrl(clean) ?? clean;
  }

  String get _statusLabel => widget.isEditable
      ? ProfileHeaderCard.savedStatus.label
      : widget.statusLabel;
  Color get _statusColor => widget.isEditable
      ? ProfileHeaderCard.savedStatus.color
      : widget.statusColor;
  Color get _statusBackground => widget.isEditable
      ? ProfileHeaderCard.savedStatus.bg
      : const Color(0xFF282254);

  @override
  void initState() {
    super.initState();
    if (widget.isEditable) {
      ProfileHeaderCard.savedAvatar = _avatar;
    }
  }

  @override
  void didUpdateWidget(covariant ProfileHeaderCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.name != widget.name) {
      _name = widget.name;
    }

    final newHandle = widget.handleAndLocation.split(' · ').first;
    if (oldWidget.handleAndLocation != widget.handleAndLocation &&
        _handle != newHandle) {
      _handle = newHandle;
    }

    if (oldWidget.bio != widget.bio) {
      _bio = widget.bio;
    }

    if (oldWidget.avatarUrl != widget.avatarUrl) {
      _avatar = _normalizeAvatar(widget.avatarUrl);
      if (widget.isEditable) {
        ProfileHeaderCard.savedAvatar = _avatar;
      }
    }
  }

  void _changeStatus() {
    showProfileStatusSheet(
      context: context,
      currentLabel: _statusLabel,
      onSelect: (opt) => setState(() => ProfileHeaderCard.savedStatus = opt),
    );
  }

  Future<void> _editProfile() async {
    final result = await Navigator.push<EditProfileResult>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          initialName: _name,
          initialUsername: _handle.replaceFirst('@', ''),
          initialBio: _bio,
          initialAvatarUrl: _avatar,
          initialFavoriteGameIds: {...ProfileFavoriteGames.selectedGameIds.value},
        ),
      ),
    );
    if (result == null || !mounted) return;

    final resolvedAvatar = _normalizeAvatar(result.avatarUrl);

    ProfileFavoriteGames.selectedGameIds.value = {...result.favoriteGameIds};
    setState(() {
      _name = result.name;
      _handle = '@${result.username}';
      _bio = result.bio;
      _avatar = resolvedAvatar;
      ProfileHeaderCard.savedAvatar = resolvedAvatar;
    });

    widget.onProfileUpdated?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProfileAvatarStatus(
              avatarUrl: _avatar,
              statusColor: _statusColor,
              isEditable: widget.isEditable,
              onAvatarTap: _editProfile,
            ),
            const SizedBox(width: 24),
            Expanded(
              child: ProfileUserStats(
                name: _name,
                followers: widget.followers,
                following: widget.following,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ProfileHandleStatusRow(
          handle: _handle,
          statusLabel: _statusLabel,
          statusColor: _statusColor,
          statusBackground: _statusBackground,
          isEditable: widget.isEditable,
          onStatusTap: _changeStatus,
        ),
        const SizedBox(height: 8),
        Text(
          _bio,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13.5,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 16),
        ProfileActionButtons(
          isEditable: widget.isEditable,
          onEditProfile: _editProfile,
          onChangeStatus: _changeStatus,
          onConnect: () {},
          onMessage: () {},
        ),
      ],
    );
  }
}