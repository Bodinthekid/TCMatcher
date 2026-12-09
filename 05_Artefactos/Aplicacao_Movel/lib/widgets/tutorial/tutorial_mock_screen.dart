import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../shared/app_bottom_nav_bar.dart';
import 'mock/community_mock.dart';
import 'mock/discover_mock.dart';
import 'mock/events_mock.dart';
import 'mock/matches_mock.dart';
import 'mock/profile_mock.dart';

/// Ecrã de demonstração do passo [index] (Discover, Matches, Community, Events
/// ou Profile), montado como o `MainShell` da app: o ecrã no corpo e a mesma
/// barra de navegação por baixo. Usa dados fictícios, por isso não depende de
/// API nem de sessão iniciada.
class TutorialMockScreen extends StatelessWidget {
  final int index;

  const TutorialMockScreen({super.key, required this.index});

  // Mesmas abas, ícones e estilo da navegação real (MainShell).
  static const _navItems = <AppBottomNavItem>[
    AppBottomNavItem(icon: Icons.people_outline, label: 'Discover', iconSize: 22),
    AppBottomNavItem(icon: Icons.bolt, label: 'Matches', iconSize: 22),
    AppBottomNavItem(icon: Icons.forum_outlined, label: 'Community', iconSize: 21),
    AppBottomNavItem(
      icon: Icons.calendar_today_outlined,
      label: 'Events',
      iconSize: 20,
    ),
    AppBottomNavItem(icon: Icons.person_outline, label: 'Profile', iconSize: 22),
  ];

  // Ecrã de telemóvel de 393x852 com ilha dinâmica e barra de início.
  static const _screenPadding = EdgeInsets.only(top: 59, bottom: 34);

  @override
  Widget build(BuildContext context) {
    final body = switch (index) {
      0 => const DiscoverMock(),
      1 => const MatchesMock(),
      2 => const CommunityMock(),
      3 => const EventsMock(),
      _ => const ProfileMock(),
    };
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        size: const Size(393, 852),
        padding: _screenPadding,
        viewPadding: _screenPadding,
        viewInsets: EdgeInsets.zero,
        textScaler: TextScaler.noScaling,
      ),
      child: IgnorePointer(
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: body,
          bottomNavigationBar: AppBottomNavBar(
            currentIndex: index,
            onTap: (_) {},
            items: _navItems,
            selectedColor: AppColors.primaryPurple,
            labelFontSize: 10.5,
            selectedFontWeight: FontWeight.w600,
            splashRadius: 26,
          ),
        ),
      ),
    );
  }
}
