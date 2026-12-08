import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import 'mock_helpers.dart';

/// Ecrã de demonstração "Community": a barra lateral com as lojas a que o
/// jogador pertence e o painel de mensagens diretas, como na aba real.
class CommunityMock extends StatelessWidget {
  const CommunityMock({super.key});

  static const _stores = <(String, Color)>[
    ('VG', AppColors.magicOrange),
    ('TT', AppColors.pokemonGold),
    ('MC', AppColors.onePieceBlue),
    ('AX', AppColors.yugiohPurple),
  ];

  Widget _storeButton(double top, String initials, Color color) => Stack(
    children: [
      mockBox(
        11,
        top,
        45,
        45,
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.18),
      ),
      mockText(
        11,
        top + 12,
        initials,
        18,
        color,
        weight: FontWeight.w700,
        width: 45,
        align: TextAlign.center,
      ),
    ],
  );

  Widget _activeCard(
    double left,
    String name,
    String game,
    String avatar,
    Color status,
  ) => Stack(
    children: [
      mockBox(
        left,
        167,
        122,
        81,
        color: AppColors.background,
        border: AppColors.cardBorder,
        radius: 14,
      ),
      mockAvatar(left + 11, 180, 31, avatar, status),
      mockText(
        left + 50,
        187,
        name,
        14,
        AppColors.textPrimary,
        weight: FontWeight.w600,
      ),
      mockText(
        left + 11,
        219,
        game,
        13,
        AppColors.accentCyan,
        weight: FontWeight.w500,
      ),
    ],
  );

  Widget _dmRow(
    double top,
    String avatar,
    Color status,
    String name,
    String time,
    String preview, {
    bool unread = false,
  }) {
    return Stack(
      children: [
        mockAvatar(81, top + 8, 43, avatar, status),
        mockText(
          136,
          top + 10,
          name,
          17,
          AppColors.textPrimary,
          weight: FontWeight.w600,
          width: 170,
        ),
        mockText(
          0,
          top + 11,
          time,
          13,
          unread ? AppColors.accentCyan : AppColors.textMuted,
          weight: unread ? FontWeight.w600 : FontWeight.w400,
          right: 16,
        ),
        mockText(
          136,
          top + 35,
          preview,
          14,
          unread ? AppColors.textPrimary : AppColors.textSecondary,
          width: 215,
        ),
        if (unread)
          mockBox(
            364,
            top + 36,
            9,
            9,
            shape: BoxShape.circle,
            color: AppColors.primaryPurple,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      // Painel com o canto superior esquerdo arredondado.
      Positioned(
        left: 67,
        top: 61,
        right: 0,
        bottom: 0,
        child: const DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(24)),
          ),
        ),
      ),
      // Barra lateral de lojas.
      mockBox(0, 80, 4, 33, color: AppColors.accentCyan, radius: 2),
      mockBox(11, 74, 45, 45, color: AppColors.primaryPurple, radius: 16),
      mockIcon(23, 86, Icons.chat_bubble, 21, AppColors.textPrimary),
      mockDivider(18, 131, 31),
      _storeButton(144, _stores[0].$1, _stores[0].$2),
      _storeButton(203, _stores[1].$1, _stores[1].$2),
      _storeButton(261, _stores[2].$1, _stores[2].$2),
      _storeButton(320, _stores[3].$1, _stores[3].$2),
      mockBox(
        11,
        379,
        45,
        45,
        shape: BoxShape.circle,
        color: AppColors.surfaceLight,
      ),
      mockIcon(23, 391, Icons.add, 21, AppColors.accentCyan),
      // Painel de mensagens.
      mockText(
        84,
        76,
        'Messages',
        24,
        AppColors.textPrimary,
        weight: FontWeight.w700,
      ),
      mockBox(
        84,
        118,
        293,
        36,
        color: AppColors.background,
        border: AppColors.cardBorder,
        radius: 18,
      ),
      mockIcon(100, 127, Icons.search, 18, AppColors.textMuted),
      mockText(124, 127, 'Search DMs', 14, AppColors.textSecondary),
      _activeCard(
        84,
        'Maya',
        'Pokémon',
        'av_maya.png',
        AppColors.statusAvailable,
      ),
      _activeCard(216, 'Eli', 'Magic', 'av_eli.png', AppColors.statusAvailable),
      _activeCard(
        348,
        'Jordan',
        'One Piece',
        'av_jordan.png',
        AppColors.statusOnline,
      ),
      mockDivider(67, 258, 326),
      _dmRow(
        265,
        'av_maya.png',
        AppColors.statusAvailable,
        'Maya Chen',
        '5m',
        'Nice! I saved a seat at table 4.',
        unread: true,
      ),
      _dmRow(
        327,
        'av_eli.png',
        AppColors.statusAvailable,
        'Eli Rivera',
        '1h',
        'GGs earlier! Up for a rematch?',
      ),
      _dmRow(
        389,
        'av_jordan.png',
        AppColors.statusOnline,
        'Jordan Brooks',
        'Yesterday',
        'Brought my trade binder',
      ),
    ],
  );
}
