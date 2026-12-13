// Folha com os filtros de eventos (categoria e jogo).
import 'package:flutter/material.dart';
import '../../../controllers/shared/events_controller.dart';
import '../../../theme/app_colors.dart';
import '../shared_widgets.dart';

void showEventsFilterSheet({
  required BuildContext context,
  required EventsController controller,
  required List<String> categories,
}) {
  const games = [
    (Icons.catching_pokemon, AppColors.pokemonGold, 'Pokémon'),
    (Icons.change_history_rounded, AppColors.yugiohPurple, 'Yu-Gi-Oh!'),
    (Icons.local_fire_department_outlined, AppColors.magicOrange, 'Magic'),
    (Icons.anchor_rounded, AppColors.onePieceBlue, 'One Piece'),
  ];

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => ListenableBuilder(
      listenable: controller,
      builder: (_, _) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Event Filters', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                  if (controller.activeFilterCount > 0)
                    TextButton(
                      onPressed: controller.clearFilters,
                      child: const Text('Reset', style: TextStyle(color: AppColors.accentCyan, fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              const Text('CATEGORY', style: TextStyle(color: AppColors.accentCyan, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: categories.map((cat) {
                  final selected = controller.selectedCategory == cat;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    onSelected: (_) => controller.setCategory(cat),
                    selectedColor: AppColors.primaryPurple,
                    backgroundColor: AppColors.background,
                    labelStyle: TextStyle(color: selected ? Colors.white : AppColors.textSecondary, fontWeight: FontWeight.w600),
                    side: BorderSide(color: selected ? AppColors.primaryPurple : AppColors.cardBorder),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              const Text('GAMES', style: TextStyle(color: AppColors.accentCyan, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(games.length, (i) {
                  final selected = controller.selectedGameFilterIndexes.contains(i);
                  return Column(
                    children: [
                      CircularGameIcon(
                        icon: games[i].$1,
                        color: selected ? games[i].$2 : Colors.white24,
                        isSelected: selected,
                        onTap: () => controller.toggleGameFilter(i),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        games[i].$3,
                        style: TextStyle(color: selected ? Colors.white : AppColors.textMuted, fontSize: 11),
                      ),
                    ],
                  );
                }),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Apply Filters', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}