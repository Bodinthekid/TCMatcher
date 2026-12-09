import 'package:flutter/material.dart';
import '../../../controllers/shared/auth_controller.dart';
import '../../../controllers/shared/events_controller.dart';
import '../../../screens/shared/create_casual_tournament_screen.dart';
import '../../../theme/app_colors.dart';
import 'events_filters_panel.dart';
import 'events_list_view.dart';
import 'tournament_details_modal.dart';
import 'tournament_filter_helper.dart';

class EventsScreenScaffold extends StatelessWidget {
  final EventsController controller;
  final List<String> categories;
  final bool primaryAppBar;

  const EventsScreenScaffold({
    super.key,
    required this.controller,
    required this.categories,
    this.primaryAppBar = true,
  });

  void _openDetails(BuildContext context, dynamic tournament) {
    final loggedUserId = AuthController.currentUserId;
    if (loggedUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session not found. Please log in again.')),
      );
      return;
    }
    TournamentFilterHelper.showEventModal(
      context,
      TournamentDetailsModal(
        tournament: tournament,
        currentUserId: loggedUserId,
        onChanged: controller.loadTournaments,
      ),
    );
  }

  Future<void> _openCreateModal(BuildContext context) async {
    final created = await TournamentFilterHelper.showEventModal<bool>(
      context,
      const CreateCasualTournamentScreen(),
    );
    if (created == true) controller.loadTournaments();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (_, _) => Scaffold(
        backgroundColor: const Color(0xFF121212),
        appBar: AppBar(
          primary: primaryAppBar,
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text(
            'STORE & CASUAL EVENTS',
            style: TextStyle(
              color: AppColors.accentCyan,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ),
        body: Column(
          children: [
            EventsFiltersPanel(
              searchController: controller.searchController,
              categories: categories,
              selectedCategory: controller.selectedCategory,
              selectedGameFilterIndexes: controller.selectedGameFilterIndexes,
              onSearchChanged: (_) => controller.applyFilters(),
              onCategoryChanged: controller.setCategory,
              onGameFilterToggled: controller.toggleGameFilter,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: EventsListView(
                isLoading: controller.isLoading,
                tournaments: controller.filteredTournaments,
                onRefresh: controller.loadTournaments,
                onTournamentTap: (t) => _openDetails(context, t),
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _openCreateModal(context),
          backgroundColor: AppColors.primaryPurple,
          child: const Icon(Icons.add, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}
