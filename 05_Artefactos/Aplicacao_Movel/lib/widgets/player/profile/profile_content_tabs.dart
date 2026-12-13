// Separadores do perfil do jogador (partidas, avaliações, torneios).
import 'package:flutter/material.dart';
import '../../../models/player/player_profile_data.dart';
import '../../../theme/app_colors.dart';
import 'profile_matches_tab.dart';
import 'profile_reviews_tab.dart';
import 'profile_tournaments_tab.dart';

class ProfileContentTabs extends StatefulWidget {
  final PlayerProfileData profileData;
  final bool isOwnProfile;
  final Future<void> Function()? onDataChanged;

  const ProfileContentTabs({
    super.key,
    required this.profileData,
    this.isOwnProfile = true,
    this.onDataChanged,
  });

  @override
  State<ProfileContentTabs> createState() => _ProfileContentTabsState();
}

class _ProfileContentTabsState extends State<ProfileContentTabs> {
  int _selectedIndex = 0;

  static const List<IconData> _icons = [
    Icons.bolt_rounded,
    Icons.star_outline_rounded,
    Icons.emoji_events_outlined,
  ];

  Widget _buildTabBar() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: List.generate(_icons.length, (i) {
          final selected = _selectedIndex == i;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _selectedIndex = i),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: selected ? Colors.white : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Icon(
                  _icons[i],
                  color: selected ? Colors.white : AppColors.textMuted,
                  size: 22,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.profileData;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildTabBar(),
        const SizedBox(height: 18),
        if (_selectedIndex == 0)
          ProfileMatchesTab(
            profileData: data,
            isOwnProfile: widget.isOwnProfile,
            onDataChanged: widget.onDataChanged,
          )
        else if (_selectedIndex == 1)
          ProfileReviewsTab(
            rating: data.rating,
            ratingCount: data.ratingCount,
            reviews: data.reviews,
          )
        else
          ProfileTournamentsTab(profileData: data),
      ],
    );
  }
}
