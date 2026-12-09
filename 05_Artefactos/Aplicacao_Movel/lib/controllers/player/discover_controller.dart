import 'package:flutter/material.dart';
import '../../data/player/nearby_players_mock.dart';
import '../../models/player/nearby_player_model.dart';

class DiscoverController extends ChangeNotifier {
  static const double collapsedSize = 0.13;
  static const double initialSize = 0.42;
  static const double maxSize = initialSize;

  final DraggableScrollableController sheetController = DraggableScrollableController();
  final FocusNode searchFocusNode = FocusNode();
  final Set<int> selectedGameFilters = {};

  bool availableToPlay = true;
  bool isTopExpanded = false;
  bool isSheetExpanded = false;
  double lastSheetSize = collapsedSize;
  List<NearbyPlayerModel> nearbyPlayers = [];
  bool isLoadingPlayers = true;

  DiscoverController() {
    sheetController.addListener(_onSheetChanged);
    searchFocusNode.addListener(_onSearchFocusChanged);
    loadNearbyPlayers();
  }

  Future<void> loadNearbyPlayers() async {
    isLoadingPlayers = true;
    notifyListeners();
    nearbyPlayers = List.of(NearbyPlayersMock.players);
    isLoadingPlayers = false;
    notifyListeners();
  }

  void jumpToCollapsed() {
    if (sheetController.isAttached) sheetController.jumpTo(collapsedSize);
  }

  void _animateSheet(double target, int ms) {
    if (!sheetController.isAttached) return;
    sheetController.animateTo(
      target,
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
    );
  }

  void closeSheet() => _animateSheet(collapsedSize, 220);
  void openSheet() => _animateSheet(initialSize, 260);
  void toggleSheet() => isSheetExpanded ? closeSheet() : openSheet();

  void _onSearchFocusChanged() {
    if (searchFocusNode.hasFocus) closeSheet();
    notifyListeners();
  }

  void _onSheetChanged() {
    if (!sheetController.isAttached) return;
    lastSheetSize = sheetController.size;
    final expanded = sheetController.size > (collapsedSize + 0.02);
    if (expanded != isSheetExpanded) {
      isSheetExpanded = expanded;
      notifyListeners();
    }
  }

  void toggleGameFilter(int index) {
    closeSheet();
    selectedGameFilters.contains(index)
        ? selectedGameFilters.remove(index)
        : selectedGameFilters.add(index);
    notifyListeners();
  }

  void toggleTopPanel() {
    closeSheet();
    isTopExpanded = !isTopExpanded;
    notifyListeners();
  }

  void setAvailableToPlay(bool value) {
    availableToPlay = value;
    notifyListeners();
  }

  @override
  void dispose() {
    sheetController.removeListener(_onSheetChanged);
    searchFocusNode.removeListener(_onSearchFocusChanged);
    sheetController.dispose();
    searchFocusNode.dispose();
    super.dispose();
  }
}
