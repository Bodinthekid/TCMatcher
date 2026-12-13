// Estrutura comum dos ecrãs de eventos (jogador e loja): pesquisa, filtros, lista
// de torneios, detalhes e botão para criar torneio.
import 'package:flutter/material.dart';
import '../../../controllers/shared/auth_controller.dart';
import '../../../controllers/shared/events_controller.dart';
import '../../../screens/shared/create_casual_tournament_screen.dart';
import '../../../theme/app_colors.dart';
import '../../player/discover/discover_featured_event_card.dart';
import 'events_search_filter_row.dart';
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

  int _parseInt(dynamic value, {required int fallback}) {
    if (value is int) return value;
    if (value == null) return fallback;
    return int.tryParse(value.toString()) ?? fallback;
  }

  String _buildRemainingSlotsLabel(dynamic tournament) {
    if (tournament is! Map) return '8 slots left';

    final maxSlots = _parseInt(tournament['max_slots'], fallback: 8);
    final registeredCount = _parseInt(
      tournament['registered_count'] ?? tournament['participants_count'],
      fallback: 0,
    );

    final remainingSlots =
        (maxSlots - registeredCount) < 0 ? 0 : (maxSlots - registeredCount);

    if (remainingSlots == 0) {
      return 'Full ($registeredCount/$maxSlots)';
    }
    if (remainingSlots == 1) {
      return '1 slot left ($registeredCount/$maxSlots)';
    }
    return '$remainingSlots slots left ($registeredCount/$maxSlots)';
  }

  void _openDetails(BuildContext context, dynamic tournament) {
    final loggedUserId = AuthController.currentUserId;
    if (loggedUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session not found. Please log in again.'),
        ),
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
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: const CreateCasualTournamentScreen(),
      ),
    );
    if (created == true) controller.loadTournaments();
  }

  Widget _buildBody(BuildContext context) {
    if (controller.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accentCyan),
      );
    }

    if (controller.filteredTournaments.isEmpty) {
      return const Center(
        child: Text(
          'No tournaments found matching your criteria.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: controller.loadTournaments,
      color: AppColors.accentCyan,
      backgroundColor: AppColors.surface,
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: 84),
        itemCount: controller.filteredTournaments.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) {
          final t = controller.filteredTournaments[i];
          final isPrivate = t['is_private'] == 1 || t['is_private'] == true;
          final isFinished =
              (t['status'] ?? 'OPEN').toString().toUpperCase() == 'FINISHED';
          final tag = isFinished
              ? 'FINISHED'
              : (isPrivate ? 'PRIVATE EVENT' : 'PUBLIC EVENT');

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openDetails(context, t),
            child: DiscoverFeaturedEventCard(
              tag: tag,
              title: (t['title'] ?? 'Casual Tournament').toString(),
              storeDetails: (t['location_name'] ?? 'TBD').toString(),
              seatsLeft: _buildRemainingSlotsLabel(t),
              gameId: t['game_id'],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (_, _) => Scaffold(
        backgroundColor: AppColors.background,
        floatingActionButton: FloatingActionButton(
          onPressed: () => _openCreateModal(context),
          backgroundColor: AppColors.primaryPurple,
          foregroundColor: Colors.white,
          child: const Icon(Icons.add_rounded, size: 28),
        ),
        body: SafeArea(
          top: primaryAppBar,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'STORE & CASUAL EVENTS',
                  style: TextStyle(
                    color: AppColors.accentCyan,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 14),
                EventsSearchFilterRow(
                  controller: controller,
                  categories: categories,
                ),
                const SizedBox(height: 16),
                Expanded(child: _buildBody(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}