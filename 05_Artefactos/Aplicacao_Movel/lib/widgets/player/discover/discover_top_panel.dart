// Painel superior do Discover (pesquisa, filtros e disponibilidade).
import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import '../../../theme/app_colors.dart';
import 'discover_available_switch.dart';
import 'discover_game_filters.dart';
import 'discover_top_search_bar.dart';

class DiscoverTopPanel extends StatelessWidget {
  final FocusNode searchFocusNode;
  final bool isTopExpanded;
  final Set<int> selectedGameFilters;
  final bool availableToPlay;
  final VoidCallback onToggleTopPanel;
  final VoidCallback onNotificationsTap;
  final ValueChanged<int> onFilterSelected;
  final ValueChanged<bool> onAvailableToPlayChanged;

  const DiscoverTopPanel({
    super.key,
    required this.searchFocusNode,
    required this.isTopExpanded,
    required this.selectedGameFilters,
    required this.availableToPlay,
    required this.onToggleTopPanel,
    required this.onNotificationsTap,
    required this.onFilterSelected,
    required this.onAvailableToPlayChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: PointerInterceptor(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.cardBorder.withValues(alpha: 0.6)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DiscoverTopSearchBar(
                    searchFocusNode: searchFocusNode,
                    isTopExpanded: isTopExpanded,
                    onToggleTopPanel: onToggleTopPanel,
                    onNotificationsTap: onNotificationsTap,
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeInOut,
                    constraints: BoxConstraints(maxHeight: isTopExpanded ? 150 : 0),
                    child: ClipRect(
                      child: SingleChildScrollView(
                        physics: const NeverScrollableScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 12),
                            DiscoverGameFilters(
                              selectedFilterIndexes: selectedGameFilters,
                              onFilterSelected: onFilterSelected,
                            ),
                            const SizedBox(height: 12),
                            DiscoverAvailableSwitch(
                              availableToPlay: availableToPlay,
                              onChanged: onAvailableToPlayChanged,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}