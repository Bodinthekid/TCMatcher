import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class DiscoverTopSearchBar extends StatelessWidget {
  final FocusNode searchFocusNode;
  final bool isTopExpanded;
  final VoidCallback onToggleTopPanel;

  const DiscoverTopSearchBar({
    super.key,
    required this.searchFocusNode,
    required this.isTopExpanded,
    required this.onToggleTopPanel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: Colors.white60),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              focusNode: searchFocusNode,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Find players or stores',
                hintStyle: TextStyle(color: Colors.white54),
                border: InputBorder.none,
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onToggleTopPanel,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: AnimatedRotation(
                turns: isTopExpanded ? 0.5 : 0.0,
                duration: const Duration(milliseconds: 220),
                child: const Icon(Icons.keyboard_arrow_down, color: AppColors.accentCyan, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
