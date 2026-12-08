import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import 'mock_helpers.dart';

/// Ecrã de demonstração "Profile" (histórico e fair play).
class ProfileMock extends StatelessWidget {
  const ProfileMock({super.key});

  Widget _match(
    double top,
    bool win,
    String vs,
    String sub,
    String score,
    String when,
  ) {
    final color = win ? AppColors.winGreen : AppColors.magicOrange;
    return Stack(
      children: [
        mockBox(
          42,
          top + 1,
          44,
          44,
          color: win ? AppColors.winGreenBg : AppColors.lossRedBg,
          radius: 12,
        ),
        mockText(
          42,
          top + 12,
          win ? 'W' : 'L',
          18,
          color,
          weight: FontWeight.w700,
          width: 44,
          align: TextAlign.center,
        ),
        mockText(
          100,
          top,
          vs,
          18,
          AppColors.textPrimary,
          weight: FontWeight.w600,
        ),
        mockText(100, top + 26, sub, 15, AppColors.textSecondary),
        mockText(
          0,
          top,
          score,
          18,
          AppColors.textPrimary,
          weight: FontWeight.w700,
          right: 42,
        ),
        mockText(0, top + 27, when, 14, AppColors.textSecondary, right: 42),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      mockBox(
        20,
        60,
        353,
        432,
        color: AppColors.surface,
        border: AppColors.cardBorder,
        radius: 22,
      ),
      mockText(
        42,
        86,
        'MATCH HISTORY',
        13,
        AppColors.accentCyan,
        weight: FontWeight.w700,
        spacing: 1.3,
      ),
      mockText(
        42,
        108,
        'This month · 8–3',
        24,
        AppColors.textPrimary,
        weight: FontWeight.w700,
      ),
      mockText(
        0,
        80,
        '73%',
        36,
        AppColors.winGreen,
        weight: FontWeight.w700,
        right: 42,
      ),
      mockText(0, 124, 'win rate', 15, AppColors.textSecondary, right: 42),
      mockDivider(42, 160, 309),
      _match(177, true, 'vs. Eli R.', 'Magic · Commander', '2–1', 'Today'),
      mockDivider(42, 240, 309),
      _match(257, false, 'vs. Nico S.', 'Pokémon · Standard', '1–2', 'Wed'),
      mockDivider(42, 320, 309),
      _match(
        337,
        true,
        'vs. Avery K.',
        'One Piece · Constructed',
        '2–0',
        'Oct 2',
      ),
      mockDivider(42, 400, 309),
      mockText(42, 432, 'Fair play', 17, AppColors.textSecondary),
      for (var i = 0; i < 5; i++)
        mockIcon(
          227 + i * 25.0,
          431,
          Icons.star_border,
          22,
          AppColors.pokemonGold,
        ),
    ],
  );
}
