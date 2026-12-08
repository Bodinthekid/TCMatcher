import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import 'mock_helpers.dart';

/// Ecrã de demonstração "Eventos" (torneios das lojas).
class EventsMock extends StatelessWidget {
  const EventsMock({super.key});

  Widget _event(
    double top,
    String? image,
    String meta,
    String title,
    String by,
    String place,
    String slots,
  ) {
    return Stack(
      children: [
        mockBox(
          20,
          top,
          353,
          150,
          color: AppColors.surface,
          border: AppColors.cardBorder,
          radius: 18,
        ),
        image == null
            ? mockLogoPanel(
                20,
                top,
                112,
                150,
                'assets/images/logo_games/opg_logo.png',
              )
            : mockImage(
                20,
                top,
                112,
                150,
                image,
                radius: const BorderRadius.horizontal(
                  left: Radius.circular(18),
                ),
              ),
        mockText(
          148,
          top + 16,
          meta,
          12,
          AppColors.magicOrange,
          weight: FontWeight.w700,
          spacing: 0.6,
          width: 205,
          height: 16 / 12,
        ),
        mockText(
          148,
          top + 38,
          title,
          19,
          AppColors.textPrimary,
          weight: FontWeight.w700,
          width: 205,
          height: 23 / 19,
        ),
        mockText(148, top + 67, by, 13, AppColors.textSecondary),
        mockIcon(
          148,
          top + 87,
          Icons.location_on_outlined,
          13,
          AppColors.magicOrange,
        ),
        mockText(165, top + 85, place, 13, AppColors.textSecondary),
        mockText(
          148,
          top + 107,
          slots,
          14,
          AppColors.winGreen,
          weight: FontWeight.w700,
        ),
      ],
    );
  }

  Widget _tab(double left, String label, bool selected) => Stack(
    children: [
      mockBox(
        left,
        152,
        111,
        44,
        color: selected ? AppColors.primaryPurple : AppColors.surface,
        border: selected ? null : AppColors.cardBorder,
        radius: 12,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.textPrimary : AppColors.textSecondary,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      mockText(
        20,
        58,
        'EVENTOS DE LOJA E CASUAIS',
        13,
        AppColors.accentCyan,
        weight: FontWeight.w700,
        spacing: 1.3,
      ),
      mockSearchBar(86, 'Pesquisa por torneio ou criador...'),
      _tab(20, 'Todos', true),
      _tab(141, 'Públicos', false),
      _tab(262, 'Privados', false),
      mockGameFilters(210),
      _event(
        274,
        'ev_magic.png',
        'MAGIC: THE GATHERING · 16/11 · 18:30',
        'Torneio do bodin',
        'Por Bodin',
        'Mercadia',
        '8 vagas máx.',
      ),
      _event(
        440,
        'ev_pokemon.png',
        'POKÉMON · 16/11 · 18:30',
        'Torneio de Pokémon',
        'Por Samuel',
        'versus',
        '24 vagas máx.',
      ),
      _event(
        606,
        null,
        'ONE PIECE · 21/11 · 17:00',
        'One Piece casual',
        'Por Henrique',
        'Arena TCG',
        '12 vagas máx.',
      ),
      mockBox(
        313,
        692,
        60,
        60,
        color: AppColors.primaryPurple,
        radius: 18,
        child: const Icon(Icons.add, size: 28, color: AppColors.textPrimary),
      ),
    ],
  );
}
