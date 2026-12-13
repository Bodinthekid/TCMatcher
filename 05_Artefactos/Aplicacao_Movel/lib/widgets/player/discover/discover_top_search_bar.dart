// Barra de pesquisa do topo do Discover, por cima do mapa.
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class DiscoverTopSearchBar extends StatelessWidget {
  final FocusNode searchFocusNode;
  final bool isTopExpanded;
  final VoidCallback onToggleTopPanel;
  final VoidCallback onNotificationsTap;

  const DiscoverTopSearchBar({
    super.key,
    required this.searchFocusNode,
    required this.isTopExpanded,
    required this.onToggleTopPanel,
    required this.onNotificationsTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(23),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              children: [
                const Icon(Icons.search, color: Colors.white60, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    focusNode: searchFocusNode,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: const InputDecoration(
                      hintText: 'Find players or stores',
                      hintStyle: TextStyle(color: Colors.white54, fontSize: 13.5),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onToggleTopPanel,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: AnimatedRotation(
                      turns: isTopExpanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 220),
                      child: const Icon(
                        Icons.keyboard_arrow_down,
                        color: AppColors.accentCyan,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onNotificationsTap,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: Colors.white,
              size: 21,
            ),
          ),
        ),
      ],
    );
  }
}