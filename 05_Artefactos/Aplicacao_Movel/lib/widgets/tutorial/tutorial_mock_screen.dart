import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../shared/app_bottom_nav_bar.dart';
import 'mock/community_mock.dart';
import 'mock/discover_mock.dart';
import 'mock/events_mock.dart';
import 'mock/matches_mock.dart';
import 'mock/profile_mock.dart';

/// Ecrã de demonstração do passo [index] (Discover, Matches, Community, Events
/// ou Profile) com a barra de navegação da app e a aba correspondente ativa.
/// Usa dados fictícios, por isso não depende de API nem de sessão iniciada.
class TutorialMockScreen extends StatelessWidget {
  final int index;

  const TutorialMockScreen({super.key, required this.index});

  // Mesmas abas e ícones da navegação real (MainShell).
  static const _navItems = <AppBottomNavItem>[
    AppBottomNavItem(icon: Icons.people_outline, label: 'Discover'),
    AppBottomNavItem(icon: Icons.bolt, label: 'Matches'),
    AppBottomNavItem(
      icon: Icons.forum_outlined,
      label: 'Community',
      iconSize: 21,
    ),
    AppBottomNavItem(
      icon: Icons.calendar_today_outlined,
      label: 'Events',
      iconSize: 20,
    ),
    AppBottomNavItem(icon: Icons.person_outline, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final body = switch (index) {
      0 => const DiscoverMock(),
      1 => const MatchesMock(),
      2 => const CommunityMock(),
      3 => const EventsMock(),
      _ => const ProfileMock(),
    };
    return IgnorePointer(
      child: Material(
        color: AppColors.background,
        child: ClipRect(
          child: Stack(
            children: [
              Positioned.fill(child: body),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                // Sem a zona segura do dispositivo: o palco já é um ecrã inteiro.
                child: MediaQuery.removePadding(
                  context: context,
                  removeBottom: true,
                  child: AppBottomNavBar(
                    currentIndex: index,
                    onTap: (_) {},
                    items: _navItems,
                    selectedColor: AppColors.primaryPurple,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
