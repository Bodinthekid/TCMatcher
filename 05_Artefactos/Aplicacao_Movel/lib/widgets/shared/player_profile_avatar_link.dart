// Avatar que abre o perfil do jogador ao tocar.
import 'package:flutter/material.dart';
import '../../screens/player/profile_screen.dart';
import '../../theme/app_colors.dart';

class PlayerProfileAvatarLink extends StatelessWidget {
  final Widget child;
  final int? userId;
  final String name;
  final String handle;
  final String avatarUrl;
  final String statusLabel;
  final Color statusColor;
  final String bio;
  final bool popBeforePush;

  const PlayerProfileAvatarLink({
    super.key,
    required this.child,
    required this.name,
    required this.handle,
    required this.avatarUrl,
    this.userId,
    this.statusLabel = 'Available to Play',
    this.statusColor = AppColors.statusAvailable,
    this.bio = '',
    this.popBeforePush = false,
  });

  void _openProfile(BuildContext context) {
    final navigator = Navigator.of(context);
    if (popBeforePush) navigator.pop();
    navigator.push(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          userId: userId,
          name: name,
          handleAndLocation: handle.startsWith('@') ? handle : '@$handle',
          avatarUrl: avatarUrl,
          statusLabel: statusLabel,
          statusColor: statusColor,
          bio: bio,
          showBackButton: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openProfile(context),
      child: child,
    );
  }
}