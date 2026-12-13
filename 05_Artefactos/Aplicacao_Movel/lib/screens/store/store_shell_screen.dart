// Estrutura principal da conta de loja: barra inferior com Community, Events e
// Profile. Cada aba tem o seu próprio Navigator (IndexedStack mantém o estado).
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shared/app_bottom_nav_bar.dart';
import 'store_community_screen.dart';
import 'store_events_screen.dart';
import 'store_profile_screen.dart';

class StoreShellScreen extends StatefulWidget {
  const StoreShellScreen({super.key});

  @override
  State<StoreShellScreen> createState() => _StoreShellScreenState();
}

class _StoreShellScreenState extends State<StoreShellScreen> {
  int _currentIndex = 0;

  final List<GlobalKey<NavigatorState>> _navigatorKeys = List.generate(
    3,
    (_) => GlobalKey<NavigatorState>(),
  );

  static const List<Widget> _screens = [
    StoreCommunityScreen(),
    StoreEventsScreen(),
    StoreProfileScreen(),
  ];

  static const List<AppBottomNavItem> _navItems = [
    AppBottomNavItem(icon: Icons.forum_outlined, label: 'Community', iconSize: 22),
    AppBottomNavItem(icon: Icons.calendar_today_outlined, label: 'Events', iconSize: 20),
    AppBottomNavItem(icon: Icons.person_outline, label: 'Profile', iconSize: 22),
  ];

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
        body: SafeArea(
          child: IndexedStack(
            index: safeIndex,
            children: List.generate(
              _screens.length,
              (i) => Navigator(
                key: _navigatorKeys[i],
                onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => _screens[i]),
              ),
            ),
          ),
        ),
        bottomNavigationBar: AppBottomNavBar(
          currentIndex: safeIndex,
          onTap: _onTabTap,
          items: _navItems,
          selectedColor: AppColors.primaryPurple,
          labelFontSize: 11,
          selectedFontWeight: FontWeight.w700,
          splashRadius: 28,
        ),
      ),
    );
  }
}