import 'package:flutter/material.dart';
import '../../../models/player/nearby_player_model.dart';
import '../../../theme/app_colors.dart';
import '../../shared/shared_widgets.dart';

class NearbyPlayersSliverList extends StatelessWidget {
  final List<NearbyPlayerModel> players;
  final bool isLoading;

  const NearbyPlayersSliverList({
    super.key,
    required this.players,
    required this.isLoading,
  });

  static ({IconData icon, Color color}) _gameStyle(String game) => switch (game) {
        'pokemon' => (icon: Icons.catching_pokemon, color: AppColors.pokemonGold),
        'magic' => (icon: Icons.local_fire_department_outlined, color: AppColors.magicOrange),
        'yugioh' => (icon: Icons.change_history_rounded, color: AppColors.yugiohPurple),
        _ => (icon: Icons.style, color: AppColors.accentCyan),
      };

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(
            child: SizedBox(
              width: 24, height: 24,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accentCyan),
            ),
          ),
        ),
      );
    }

    if (players.isEmpty) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(child: Text('Sem jogadores por perto.', style: TextStyle(color: Colors.white54))),
        ),
      );
    }

    return SliverList.separated(
      itemCount: players.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final p = players[i];
        final style = _gameStyle(p.game);
        return CompactPlayerCard(
          name: p.name,
          subtitle: '${p.distanceLabel} away · ${p.isReady ? 'READY' : 'BUSY'}',
          avatarUrl: p.avatarUrl ?? 'https://i.pravatar.cc/150?u=${p.id}',
          statusColor: p.isReady ? AppColors.statusAvailable : Colors.white38,
          gameIcon: style.icon,
          gameColor: style.color,
          isHighlighted: i == 0,
        );
      },
    );
  }
}
