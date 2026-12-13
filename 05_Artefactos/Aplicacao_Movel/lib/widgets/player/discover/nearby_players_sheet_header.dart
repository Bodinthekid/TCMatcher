// Cabeçalho fixo da folha deslizante de jogadores por perto.
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class NearbyPlayersSheetHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final bool isSheetExpanded;
  final bool isLoading;
  final int playerCount;
  final VoidCallback onToggleSheet;

  NearbyPlayersSheetHeaderDelegate({
    required this.height,
    required this.isSheetExpanded,
    required this.isLoading,
    required this.playerCount,
    required this.onToggleSheet,
  });

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      height: height,
      color: AppColors.surface,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onToggleSheet,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                Container(
                  width: 36, height: 4,
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Nearby Players',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold, color: Colors.white,
                              ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          isSheetExpanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up,
                          color: AppColors.accentCyan,
                          size: 20,
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.accentCyan.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isLoading ? '...' : '$playerCount nearby',
                        style: const TextStyle(color: AppColors.accentCyan, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant NearbyPlayersSheetHeaderDelegate oldDelegate) => true;
}
