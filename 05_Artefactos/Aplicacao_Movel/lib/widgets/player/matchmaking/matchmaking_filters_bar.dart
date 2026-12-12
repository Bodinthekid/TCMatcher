import 'package:flutter/material.dart';
import '../../../controllers/player/matchmaking_controller.dart';
import '../../../theme/app_colors.dart';
import 'preference_popups.dart';

/// Chips de filtros rápidos: distância e estilo de jogo.
/// (Jogo e formato mudam-se no cartão do topo.)
class MatchmakingFiltersBar extends StatelessWidget {
  final MatchmakingController controller;

  const MatchmakingFiltersBar({super.key, required this.controller});

  Widget _chip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: AppColors.accentCyan, size: 16),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.expand_more_rounded,
                  color: AppColors.textMuted, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = controller.preferences;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _chip(
            icon: Icons.location_on_outlined,
            label: '${prefs.distanceKm} km',
            onTap: () async {
              final result = await PreferencePopups.showDistanceDialog(
                context,
                currentDistance: prefs.distanceKm,
              );
              if (result != null) await controller.updateDistance(result);
            },
          ),
          _chip(
            icon: Icons.people_outline_rounded,
            label: prefs.playStyle.label,
            onTap: () async {
              final result = await PreferencePopups.showPlayStyleDialog(
                context,
                currentPlayStyle: prefs.playStyle,
              );
              if (result != null) await controller.updatePlayStyle(result);
            },
          ),
        ],
      ),
    );
  }
}
