import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import 'mock_helpers.dart';

/// Ecrã de demonstração "Partidas" (marcar um jogo).
class MatchesMock extends StatelessWidget {
  const MatchesMock({super.key});

  Widget _row(double top, IconData icon, String label, String value) => Stack(
    children: [
      mockBox(36, top, 42, 42, color: AppColors.accentCyanDark, radius: 12),
      mockIcon(46, top + 10, icon, 22, AppColors.accentCyan),
      mockText(94, top + 10, label, 17, AppColors.textSecondary),
      mockText(
        0,
        top + 10,
        value,
        17,
        AppColors.textPrimary,
        weight: FontWeight.w500,
        right: 63,
      ),
      mockIcon(336, top + 11, Icons.chevron_right, 20, AppColors.textSecondary),
    ],
  );

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      mockText(
        20,
        58,
        'PARTIDAS',
        13,
        AppColors.accentCyan,
        weight: FontWeight.w700,
        spacing: 1.3,
      ),
      mockText(
        20,
        76,
        'Encontra uma partida',
        32,
        AppColors.textPrimary,
        weight: FontWeight.w700,
        width: 300,
        fit: true,
      ),
      mockHeaderButton(65, Icons.history),
      mockBox(
        20,
        134,
        353,
        136,
        color: AppColors.primaryPurple.withValues(alpha: 0.12),
        border: AppColors.primaryPurpleDark,
        borderWidth: 1.5,
        radius: 20,
      ),
      mockBox(
        36,
        150,
        186,
        34,
        color: AppColors.primaryPurple.withValues(alpha: 0.2),
        border: AppColors.primaryPurple.withValues(alpha: 0.4),
        radius: 999,
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.circle, size: 8, color: AppColors.statusAvailable),
              SizedBox(width: 8),
              Text(
                'Disponível para jogar',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
      mockBox(
        286,
        163,
        9,
        9,
        shape: BoxShape.circle,
        color: AppColors.accentCyan,
      ),
      mockText(
        301,
        157,
        '12 perto',
        15,
        AppColors.textPrimary,
        weight: FontWeight.w500,
      ),
      mockBox(
        36,
        198,
        56,
        56,
        color: AppColors.magicOrange.withValues(alpha: 0.16),
        border: AppColors.magicOrange,
        radius: 14,
      ),
      mockIcon(
        51,
        213,
        Icons.local_fire_department_outlined,
        26,
        AppColors.magicOrange,
      ),
      mockText(
        106,
        202,
        'Magic: The Gathering',
        19,
        AppColors.textPrimary,
        weight: FontWeight.w700,
      ),
      mockText(106, 230, 'Commander · Casual', 15, AppColors.textSecondary),
      mockIcon(335, 215, Icons.edit_outlined, 22, AppColors.accentCyan),
      mockBox(
        20,
        286,
        353,
        216,
        color: AppColors.surface,
        border: AppColors.cardBorder,
        radius: 20,
      ),
      _row(301, Icons.location_on_outlined, 'Distância', 'Até 8 km'),
      mockDivider(20, 358, 353),
      _row(373, Icons.access_time, 'Hora de início', 'Agora'),
      mockDivider(20, 430, 353),
      _row(445, Icons.people_outline, 'Estilo de jogo', 'Casual'),
      mockBox(
        20,
        518,
        353,
        124,
        color: AppColors.surface,
        border: AppColors.cardBorder,
        radius: 20,
      ),
      mockText(
        36,
        536,
        'MUITO COMPATÍVEL',
        13,
        AppColors.accentCyan,
        weight: FontWeight.w700,
        spacing: 1.3,
      ),
      mockText(
        0,
        535,
        '92% compatível',
        15,
        AppColors.winGreen,
        weight: FontWeight.w700,
        right: 36,
      ),
      mockAvatar(36, 566, 50, 'av_eli.png', AppColors.statusAvailable),
      mockText(
        100,
        570,
        'Eli Rivera',
        18,
        AppColors.textPrimary,
        weight: FontWeight.w600,
      ),
      mockText(100, 596, '2,3 km · 4,9 fair play', 14, AppColors.textSecondary),
      mockIcon(316, 582, Icons.star_border, 20, AppColors.pokemonGold),
      mockText(
        342,
        583,
        '4,9',
        16,
        AppColors.textPrimary,
        weight: FontWeight.w700,
      ),
      mockBox(
        20,
        656,
        353,
        54,
        color: AppColors.primaryPurple,
        radius: 16,
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bolt, size: 22, color: AppColors.textPrimary),
              SizedBox(width: 10),
              Text(
                'Procurar jogo',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
      mockText(
        36,
        720,
        'Só partilhamos as tuas preferências de jogo e a distância aproximada.',
        13,
        AppColors.textSecondary,
        width: 320,
        height: 18 / 13,
        align: TextAlign.center,
      ),
    ],
  );
}
