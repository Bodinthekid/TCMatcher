import 'package:flutter/material.dart';
import '../../controllers/player/match_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shared/app_bottom_nav_bar.dart';
import 'discover_screen.dart';
import 'events_screen.dart';
import 'matchmaking_screen.dart';
import 'player_community_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  final List<GlobalKey<NavigatorState>> _navigatorKeys = List.generate(
    5,
    (_) => GlobalKey<NavigatorState>(),
  );

  static const List<Widget> _screens = [
    DiscoverScreen(),
    MatchmakingScreen(),
    PlayerCommunityScreen(),
    EventsScreen(),
    ProfileScreen(),
  ];

  static const List<AppBottomNavItem> _navItems = [
    AppBottomNavItem(icon: Icons.people_outline, label: 'Discover', iconSize: 22),
    AppBottomNavItem(icon: Icons.bolt, label: 'Matches', iconSize: 22),
    AppBottomNavItem(icon: Icons.forum_outlined, label: 'Community', iconSize: 21),
    AppBottomNavItem(icon: Icons.calendar_today_outlined, label: 'Events', iconSize: 20),
    AppBottomNavItem(icon: Icons.person_outline, label: 'Profile', iconSize: 22),
  ];

  @override
  void initState() {
    super.initState();
    // Convites e partidas: atualiza a cada 8 s enquanto o jogador está na app.
    MatchController.instance.startPolling();
  }

  @override
  void dispose() {
    MatchController.instance.stopPolling();
    super.dispose();
  }

  void _onTabTap(int index) {
    if (index == _currentIndex) {
      _navigatorKeys[index].currentState?.popUntil((route) => route.isFirst);
      return;
    }
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final safeIndex = _currentIndex.clamp(0, _screens.length - 1);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final nav = _navigatorKeys[safeIndex].currentState;
        if (nav != null && nav.canPop()) nav.pop();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: IndexedStack(
          index: safeIndex,
          children: List.generate(
            _screens.length,
            (i) => Navigator(
              key: _navigatorKeys[i],
              onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => _screens[i]),
            ),
          ),
        ),
        bottomNavigationBar: ListenableBuilder(
          listenable: MatchController.instance,
          builder: (context, _) => AppBottomNavBar(
            currentIndex: safeIndex,
            onTap: _onTabTap,
            items: _navItems,
            selectedColor: AppColors.primaryPurple,
            labelFontSize: 10.5,
            selectedFontWeight: FontWeight.w600,
            splashRadius: 26,
            // Badge na aba Matches com os convites por responder.
            badges: {1: MatchController.instance.incomingInviteCount},
          ),
        ),
      ),
    );
  }
}