import 'package:flutter/material.dart';
import '../../../models/player/player_profile_data.dart';
import 'profile_favorite_games.dart';
import 'profile_header_card.dart';
import 'profile_match_log_card.dart';

class ProfileScreenBody extends StatelessWidget {
  final String displayName;
  final String displayHandle;
  final String displayAvatarUrl;
  final String displayStatusLabel;
  final Color displayStatusColor;
  final String displayBio;
  final PlayerProfileData profileData;
  final Set<String>? mockFavoriteGameIds;
  final bool isEditable;
  final Future<void> Function() onRefresh;

  const ProfileScreenBody({
    super.key,
    required this.displayName,
    required this.displayHandle,
    required this.displayAvatarUrl,
    required this.displayStatusLabel,
    required this.displayStatusColor,
    required this.displayBio,
    required this.profileData,
    required this.mockFavoriteGameIds,
    required this.isEditable,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProfileHeaderCard(
                name: displayName,
                handleAndLocation: displayHandle,
                avatarUrl: displayAvatarUrl,
                statusLabel: displayStatusLabel,
                statusColor: displayStatusColor,
                bio: displayBio,
                followers: profileData.followers,
                following: profileData.following,
                isEditable: isEditable,
                onProfileUpdated: onRefresh,
              ),
              const SizedBox(height: 22),
              ProfileFavoriteGames(isEditable: isEditable, gameIds: mockFavoriteGameIds),
              const SizedBox(height: 20),
              ProfileMatchLogCard(profileData: profileData),
            ],
          ),
        ),
      ),
    );
  }
}
