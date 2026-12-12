import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

class FavoriteGameOption {
  final String id;

  /// Id do jogo na tabela `tcg_games` do backend.
  final int apiId;
  final String label;
  final IconData icon;
  final Color color;

  const FavoriteGameOption({
    required this.id,
    required this.apiId,
    required this.label,
    required this.icon,
    required this.color,
  });
}

const List<FavoriteGameOption> kFavoriteGameOptions = [
  FavoriteGameOption(
    id: 'pokemon',
    apiId: 2,
    label: 'PokÃ©mon',
    icon: Icons.catching_pokemon,
    color: AppColors.pokemonGold,
  ),
  FavoriteGameOption(
    id: 'magic',
    apiId: 1,
    label: 'Magic',
    icon: Icons.local_fire_department_outlined,
    color: AppColors.magicOrange,
  ),
  FavoriteGameOption(
    id: 'one_piece',
    apiId: 3,
    label: 'One Piece',
    icon: Icons.anchor_rounded,
    color: AppColors.onePieceBlue,
  ),
  FavoriteGameOption(
    id: 'yugioh',
    apiId: 4,
    label: 'Yu-Gi-Oh!',
    icon: Icons.change_history_rounded,
    color: AppColors.yugiohPurple,
  ),
];

/// Converte ids do app ('magic', ...) nos ids numéricos do backend.
List<int> favoriteGameApiIds(Iterable<String> optionIds) => kFavoriteGameOptions
    .where((o) => optionIds.contains(o.id))
    .map((o) => o.apiId)
    .toList();

/// Converte ids numéricos do backend nos ids do app ('magic', ...).
Set<String> favoriteGameOptionIds(Iterable<int> apiIds) => kFavoriteGameOptions
    .where((o) => apiIds.contains(o.apiId))
    .map((o) => o.id)
    .toSet();
