import 'package:flutter/material.dart';

import '../../../data/tutorial_mock_data.dart';
import '../../../theme/app_colors.dart';
import '../../events/events_filters_panel.dart';
import '../../events/events_list_view.dart';

/// Ecrã de demonstração "Events": a mesma estrutura do [EventsScreen]
/// (filtros, lista de torneios e botão +), com torneios fictícios em vez de
/// os pedir à API.
class EventsMock extends StatefulWidget {
  const EventsMock({super.key});

  @override
  State<EventsMock> createState() => _EventsMockState();
}

class _EventsMockState extends State<EventsMock> {
  final TextEditingController _searchController = TextEditingController();
  late final List<Map<String, dynamic>> _tournaments =
      buildTutorialTournaments();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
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
            searchController: _searchController,
            categories: const ['All', 'Public', 'Private'],
            selectedCategory: 'All',
            selectedGameFilterIndexes: const {},
            onSearchChanged: (_) {},
            onCategoryChanged: (_) {},
            onGameFilterToggled: (_) {},
          ),
          const SizedBox(height: 8),
          Expanded(
            child: EventsListView(
              isLoading: false,
              tournaments: _tournaments,
              onRefresh: () async {},
              onTournamentTap: (_) {},
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: AppColors.primaryPurple,
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
    );
  }
}
