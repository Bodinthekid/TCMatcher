import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

class AppBottomNavItem {
  final IconData icon;
  final String label;
  final double iconSize;

  const AppBottomNavItem({required this.icon, required this.label, this.iconSize = 22});
}

class AppBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AppBottomNavItem> items;
  final Color selectedColor;
  final double labelFontSize;
  final FontWeight selectedFontWeight;
  final double splashRadius;

  /// Número a mostrar num badge por índice de aba (ex.: {1: 2}).
  final Map<int, int> badges;

  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    required this.selectedColor,
    this.labelFontSize = 10.5,
    this.selectedFontWeight = FontWeight.w600,
    this.splashRadius = 26,
    this.badges = const {},
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: Container(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.cardBorder, width: 1))),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(
              children: List.generate(items.length, (i) {
                final item = items[i];
                final selected = i == currentIndex;
                final color = selected ? selectedColor : AppColors.textSecondary;
                return Expanded(
                  child: InkResponse(
                    onTap: () => onTap(i),
                    radius: splashRadius,
                    containedInkWell: false,
                    highlightShape: BoxShape.circle,
                    splashFactory: InkRipple.splashFactory,
                    splashColor: selectedColor.withValues(alpha: 0.2),
                    highlightColor: selectedColor.withValues(alpha: 0.08),
                    child: SizedBox.expand(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Badge(
                            isLabelVisible: (badges[i] ?? 0) > 0,
                            backgroundColor: AppColors.errorRed,
                            label: Text('${badges[i] ?? 0}'),
                            child: Icon(item.icon, size: item.iconSize, color: color),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: color,
                              fontSize: labelFontSize,
                              fontWeight: selected ? selectedFontWeight : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
