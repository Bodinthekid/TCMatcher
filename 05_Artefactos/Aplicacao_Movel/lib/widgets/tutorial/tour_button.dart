import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Botão do tutorial: preenchido (primário) ou só com contorno (secundário).
class TourButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool outline;
  final double width;
  final double height;

  const TourButton({
    super.key,
    required this.label,
    required this.onTap,
    this.outline = false,
    this.width = 120,
    this.height = 44,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: outline ? Colors.transparent : AppColors.primaryPurple,
          borderRadius: BorderRadius.circular(12),
          border: outline ? Border.all(color: AppColors.cardBorder) : null,
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
