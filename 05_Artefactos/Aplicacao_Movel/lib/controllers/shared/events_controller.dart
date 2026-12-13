// Estado da lista de eventos/torneios: carrega os torneios da API, aplica a pesquisa,
// as categorias (All/Mine/Public/Private) e os filtros por jogo.
import 'package:flutter/material.dart';
import '../../widgets/shared/events/tournament_filter_helper.dart';
import 'auth_controller.dart';
import 'tournament_controller.dart';

class EventsController extends ChangeNotifier {
  final bool includeCurrentUserFilter;
  final TextEditingController searchController = TextEditingController();
  final Set<int> selectedGameFilterIndexes = {};

  List<dynamic> _allTournaments = [];
  List<dynamic> filteredTournaments = [];
  bool isLoading = true;
  String selectedCategory = 'All';

  EventsController({this.includeCurrentUserFilter = false});

  int get activeFilterCount =>
      (selectedCategory != 'All' ? 1 : 0) + selectedGameFilterIndexes.length;

  Future<void> loadTournaments() async {
    isLoading = true;
    notifyListeners();

    _allTournaments = await TournamentController.getTournamentsList();
    _applyFilters(notify: false);
    isLoading = false;
    notifyListeners();
  }

  void applyFilters() => _applyFilters(notify: true);

  void _applyFilters({required bool notify}) {
    filteredTournaments = TournamentFilterHelper.filter(
      tournaments: _allTournaments,
      query: searchController.text,
      selectedCategory: selectedCategory,
      selectedGameIndexes: selectedGameFilterIndexes,
      currentUserId: includeCurrentUserFilter
          ? AuthController.currentUserId?.toString()
          : null,
    );
    if (notify) notifyListeners();
  }

  void setCategory(String category) {
    selectedCategory = category;
    _applyFilters(notify: true);
  }

  void toggleGameFilter(int index) {
    selectedGameFilterIndexes.contains(index)
        ? selectedGameFilterIndexes.remove(index)
        : selectedGameFilterIndexes.add(index);
    _applyFilters(notify: true);
  }

  void clearFilters() {
    selectedCategory = 'All';
    selectedGameFilterIndexes.clear();
    _applyFilters(notify: true);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}