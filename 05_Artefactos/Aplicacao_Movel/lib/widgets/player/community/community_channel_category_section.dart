// Secção de uma categoria de canais (título que abre/fecha e os canais dentro dela).
import 'package:flutter/material.dart';
import '../../../models/store/store_community_models.dart';
import '../../../theme/app_colors.dart';
import 'community_channel_tile.dart';

class CommunityChannelCategorySection extends StatelessWidget {
  final String category;
  final List<CommunityChannel> channels;
  final String? selectedChannelId;
  final bool isCollapsed;
  final double horizontalPadding;
  final VoidCallback onToggleCollapse;
  final ValueChanged<CommunityChannel> onChannelSelected;

  const CommunityChannelCategorySection({
    super.key,
    required this.category,
    required this.channels,
    required this.selectedChannelId,
    required this.isCollapsed,
    required this.onToggleCollapse,
    required this.onChannelSelected,
    this.horizontalPadding = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onToggleCollapse,
          child: Padding(
            padding: EdgeInsets.fromLTRB(horizontalPadding, 10, horizontalPadding, 6),
            child: Row(
              children: [
                Icon(
                  isCollapsed
                      ? Icons.keyboard_arrow_right_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: AppColors.textMuted,
                  size: 17,
                ),
                const SizedBox(width: 4),
                Text(
                  category,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!isCollapsed)
          ...channels.map(
            (c) => CommunityChannelTile(
              channel: c,
              isSelected: c.id == selectedChannelId,
              onTap: () => onChannelSelected(c),
            ),
          ),
      ],
    );
  }
}
