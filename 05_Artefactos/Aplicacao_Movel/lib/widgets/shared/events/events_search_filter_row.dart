// Linha com a pesquisa e o botão de filtros dos eventos.
import 'package:flutter/material.dart';
import '../../../controllers/shared/events_controller.dart';
import '../../../theme/app_colors.dart';
import 'events_filter_sheet.dart';

class EventsSearchFilterRow extends StatelessWidget {
  final EventsController controller;
  final List<String> categories;

  const EventsSearchFilterRow({
    super.key,
    required this.controller,
    required this.categories,
  });

  @override
  Widget build(BuildContext context) {
    final activeCount = controller.activeFilterCount;

    return Row(
      children: [
        Expanded(
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              children: [
                const Icon(Icons.search, color: AppColors.textSecondary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: controller.searchController,
                    onChanged: (_) => controller.applyFilters(),
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: const InputDecoration(
                      hintText: 'Search by tournament or creator...',
                      hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 14),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: () => showEventsFilterSheet(
            context: context,
            controller: controller,
            categories: categories,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.primaryPurpleDark,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: activeCount > 0 ? AppColors.accentCyan : AppColors.primaryPurple,
                    width: 1.5,
                  ),
                ),
                child: const Icon(Icons.tune_rounded, color: AppColors.accentCyan, size: 20),
              ),
              if (activeCount > 0)
                Positioned(
                  right: -2,
                  top: -2,
                  child: CircleAvatar(
                    radius: 9,
                    backgroundColor: AppColors.accentCyan,
                    child: Text(
                      '$activeCount',
                      style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}