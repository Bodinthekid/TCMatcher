import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Ícone e cor de cada jogo (ids de `tcg_games`).
class GameVisuals {
  final IconData icon;
  final Color color;

  const GameVisuals(this.icon, this.color);

  static GameVisuals of(int gameId) {
    switch (gameId) {
      case 1:
        return const GameVisuals(
            Icons.local_fire_department_outlined, AppColors.magicOrange);
      case 2:
        return const GameVisuals(Icons.catching_pokemon, AppColors.pokemonGold);
      case 3:
        return const GameVisuals(Icons.anchor_rounded, AppColors.onePieceBlue);
      case 4:
        return const GameVisuals(
            Icons.change_history_rounded, AppColors.yugiohPurple);
      default:
        return const GameVisuals(Icons.style_outlined, AppColors.accentCyan);
    }
  }
}
