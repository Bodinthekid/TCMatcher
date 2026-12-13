// Ícone das DMs no topo da barra lateral de comunidades.
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class CommunityDmRailIcon extends StatelessWidget {
  final bool isSelected;
  final bool hasUnread;

  const CommunityDmRailIcon({super.key, required this.isSelected, required this.hasUnread});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          color: isSelected ? AppColors.primaryPurple : AppColors.surfaceLight,
          child: Icon(
            Icons.chat_bubble_rounded,
            color: isSelected ? Colors.white : AppColors.textSecondary,
            size: 21,
          ),
        ),
        if (hasUnread && !isSelected)
          Positioned(
            right: 4,
            bottom: 4,
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: AppColors.errorRed,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.background, width: 1.5),
              ),
            ),
          ),
      ],
    );
  }
}
