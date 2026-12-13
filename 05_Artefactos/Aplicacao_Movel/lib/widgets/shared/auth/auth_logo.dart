// Logótipo mostrado nos ecrãs de login e registo.
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class AuthLogo extends StatelessWidget {
  final IconData fallbackIcon;

  const AuthLogo({
    super.key,
    this.fallbackIcon = Icons.style_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10.0),
      child: Image.asset(
        'assets/images/logo2.png',
        cacheWidth: 750,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Icon(
            fallbackIcon,
            size: 48,
            color: AppColors.primaryPurple,
          ),
        ),
      ),
    );
  }
}
