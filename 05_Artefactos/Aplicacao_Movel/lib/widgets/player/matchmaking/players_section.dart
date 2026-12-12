import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

/// Lista de cartões de jogadores com título.
class PlayersSection extends StatelessWidget {
  final String title;
  final List<Widget> cards;

  const PlayersSection({super.key, required this.title, required this.cards});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.accentCyan,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 12),
        for (final card in cards) ...[card, const SizedBox(height: 12)],
      ],
    );
  }
}
