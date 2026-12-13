// Separadores do perfil da loja (torneios, avaliações, sobre).
import 'package:flutter/material.dart';
import '../../../models/store/store_profile_data.dart';
import '../../../theme/app_colors.dart';
import 'store_about_tab.dart';
import 'store_reviews_tab.dart';
import 'store_tournaments_tab.dart';

class StoreProfileContentTabs extends StatefulWidget {
  final StoreProfileData storeData;
  final VoidCallback? onRate;
  const StoreProfileContentTabs({super.key, required this.storeData, this.onRate});

  @override
  State<StoreProfileContentTabs> createState() => _StoreProfileContentTabsState();
}

class _StoreProfileContentTabsState extends State<StoreProfileContentTabs> {
  int _selectedTab = 0;

  Widget _tabIcon(int index, IconData icon) {
    final active = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: active ? Colors.white : AppColors.cardBorder, width: active ? 2 : 1),
            ),
          ),
          child: Icon(icon, color: active ? Colors.white : AppColors.textMuted, size: 22),
        ),
      ),
    );
  }

  Widget _selectedView() => switch (_selectedTab) {
        1 => StoreReviewsTab(storeData: widget.storeData, onRate: widget.onRate),
        2 => StoreAboutTab(storeData: widget.storeData),
        _ => StoreTournamentsTab(storeData: widget.storeData),
      };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _tabIcon(0, Icons.emoji_events_outlined),
            _tabIcon(1, Icons.star_outline_rounded),
            _tabIcon(2, Icons.storefront_outlined),
          ],
        ),
        const SizedBox(height: 14),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: KeyedSubtree(key: ValueKey(_selectedTab), child: _selectedView()),
        ),
      ],
    );
  }
}
