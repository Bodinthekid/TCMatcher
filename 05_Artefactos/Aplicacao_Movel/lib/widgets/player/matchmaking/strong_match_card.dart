import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

/// Destaque do jogador mais compatível ("Strong match").
class StrongMatchCard extends StatelessWidget {
  final Widget card;

  const StrongMatchCard({super.key, required this.card});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'STRONG MATCH',
          style: TextStyle(
            color: AppColors.accentCyan,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 10),
        card,
      ],
    );
  }
}
