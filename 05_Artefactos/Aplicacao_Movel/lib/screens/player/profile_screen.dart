import 'package:flutter/material.dart';
import '../../controllers/player/profile_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/profile/profile_menu_drawer.dart';
import '../../widgets/player/profile/profile_screen_body.dart';

class ProfileScreen extends StatefulWidget {
  final String? name;
  final String? handleAndLocation;
  final String avatarUrl;
  final String statusLabel;
  final Color statusColor;
  final String bio;
  final bool showBackButton;

  const ProfileScreen({
    super.key,
    this.name,
    this.handleAndLocation,
    this.avatarUrl = '',
    this.statusLabel = 'Available to Play',
    this.statusColor = AppColors.statusAvailable,
    this.bio = 'Competitive Standard player & casual Commander enthusiast. Always down for local matches!',
    this.showBackButton = false,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _controller = ProfileController();

  @override
  void initState() {
    super.initState();
    if (!widget.showBackButton) _controller.loadMyProfile();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) {
        final data = _controller.resolveViewData(
          showBackButton: widget.showBackButton,
          name: widget.name,
          handleAndLocation: widget.handleAndLocation,
          avatarUrl: widget.avatarUrl,
          statusLabel: widget.statusLabel,
          statusColor: widget.statusColor,
          bio: widget.bio,
        );

        return Scaffold(
          backgroundColor: AppColors.background,
          endDrawer: widget.showBackButton ? null : const ProfileMenuDrawer(),
          appBar: AppBar(
            backgroundColor: AppColors.background,
            elevation: 0,
            automaticallyImplyLeading: widget.showBackButton,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              if (!widget.showBackButton)
                Builder(
                  builder: (ctx) => IconButton(
                    icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 28),
                    onPressed: () => Scaffold.of(ctx).openEndDrawer(),
                  ),
                ),
              const SizedBox(width: 8),
            ],
          ),
          body: ProfileScreenBody(
            displayName: data.displayName,
            displayHandle: data.displayHandle,
            displayAvatarUrl: data.displayAvatarUrl,
            displayStatusLabel: data.displayStatusLabel,
            displayStatusColor: data.displayStatusColor,
            displayBio: data.displayBio,
            profileData: data.profileData,
            mockFavoriteGameIds: data.mockProfile?.favoriteGameIds,
            isEditable: !widget.showBackButton,
            onRefresh: widget.showBackButton ? () async {} : _controller.loadMyProfile,
          ),
        );
      },
    );
  }
}
