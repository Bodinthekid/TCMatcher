// Controller do ecrã Discover: gere a pesquisa, os filtros de jogo e a folha deslizante
// (DraggableScrollableSheet) com a lista de jogadores por perto por cima do mapa.
import 'package:flutter/material.dart';

import '../../models/player/nearby_player_model.dart';
import 'player_presence_controller.dart';

class DiscoverController extends ChangeNotifier {
  static const double collapsedSize = 0.13;
  static const double initialSize = 0.42;
  static const double maxSize = initialSize;

  static const Map<int, String> _gameSlugByIndex = {
    0: 'pokemon',
    1: 'yugioh',
    2: 'magic',
    3: 'onepiece',
  };

  final PlayerPresenceController _presence = PlayerPresenceController.instance;

  final DraggableScrollableController sheetController =
      DraggableScrollableController();
  final FocusNode searchFocusNode = FocusNode();
  final Set<int> selectedGameFilters = {};

  bool isTopExpanded = false;
  bool isSheetExpanded = false;
  double lastSheetSize = collapsedSize;
  bool _isDisposed = false;

  DiscoverController() {
    sheetController.addListener(_onSheetChanged);
    searchFocusNode.addListener(_onSearchFocusChanged);
    _presence.addListener(_onPresenceChanged);
  }

  bool get availableToPlay => _presence.isAvailableToPlay;
  bool get isDiscoverable => _presence.isDiscoverable;
  bool get isUpdatingAvailability => _presence.isUpdating;
  bool get isLoadingPlayers => _presence.isLoadingPlayers;
  List<NearbyPlayerModel> get nearbyPlayers => _presence.nearbyPlayers;
  String? get errorMessage => _presence.errorMessage;
  int get radiusMeters => _presence.radiusMeters;

  String? get _activeGameFilter {
    if (selectedGameFilters.isEmpty) return null;
    return _gameSlugByIndex[selectedGameFilters.first];
  }

  void _onPresenceChanged() => _safeNotify();

  Future<void> loadNearbyPlayers() async {
    if (_isDisposed) return;
    await _presence.refreshNearbyPlayers();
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
    _safeNotify();
  }

  void _onSheetChanged() {
    if (!sheetController.isAttached) return;
    lastSheetSize = sheetController.size;
    final expanded = sheetController.size > (collapsedSize + 0.02);
    if (expanded != isSheetExpanded) {
      isSheetExpanded = expanded;
      _safeNotify();
    }
  }

  void toggleGameFilter(int index) {
    closeSheet();
    if (selectedGameFilters.contains(index)) {
      selectedGameFilters.remove(index);
    } else {
      selectedGameFilters
        ..clear()
        ..add(index);
    }
    _presence.setGameFilter(_activeGameFilter);
    _safeNotify();
  }

  void toggleTopPanel() {
    closeSheet();
    isTopExpanded = !isTopExpanded;
    _safeNotify();
  }

  Future<void> setAvailableToPlay(bool value) async {
    if (_isDisposed) return;

    final ok = await _presence.setStatus(
      value
          ? PlayerPresenceStatus.availableToPlay
          : PlayerPresenceStatus.offline,
    );

    if (ok && value && !_isDisposed) {
      openSheet();
    }
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _presence.removeListener(_onPresenceChanged);
    sheetController.removeListener(_onSheetChanged);
    searchFocusNode.removeListener(_onSearchFocusChanged);
    sheetController.dispose();
    searchFocusNode.dispose();
    super.dispose();
  }
}
