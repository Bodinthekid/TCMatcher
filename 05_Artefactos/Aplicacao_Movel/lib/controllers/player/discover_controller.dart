import 'package:flutter/material.dart';

import '../../models/player/nearby_player_model.dart';
import 'player_presence_controller.dart';

/// Controlador da aba Discover.
/// Atua como ponte entre a UI (sheet, filtros de jogo, painel superior) e o
/// [PlayerPresenceController], que detém a fonte única de verdade da presença
/// (`availableToPlay`, `online`, `offline`) e da lista de jogadores próximos.
class DiscoverController extends ChangeNotifier {
  static const double collapsedSize = 0.13;
  static const double initialSize = 0.42;
  static const double maxSize = initialSize;

  // Mapeia o índice visual dos chips de filtro para o slug esperado pelo backend.
  static const Map<int, String> _gameSlugByIndex = {
    0: 'pokemon',
    1: 'magic',
    2: 'yugioh',
    3: 'onepiece',
  };

  // Singleton partilhado com o Perfil e ciclo de vida da app.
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
    // Escuta mudanças feitas no Perfil (ex.: trocar para "Available to Play" ou "Offline").
    _presence.addListener(_onPresenceChanged);
  }

  /// Verdadeiro apenas quando o utilizador está explicitamente em "Available to Play".
  bool get availableToPlay => _presence.isAvailableToPlay;

  /// Verdadeiro quando o utilizador está visível na descoberta (`availableToPlay` ou `online`).
  bool get isDiscoverable => _presence.isDiscoverable;

  bool get isUpdatingAvailability => _presence.isUpdating;
  bool get isLoadingPlayers => _presence.isLoadingPlayers;
  List<NearbyPlayerModel> get nearbyPlayers => _presence.nearbyPlayers;
  String? get errorMessage => _presence.errorMessage;
  int get radiusMeters => _presence.radiusMeters;

  // Devolve o filtro de jogo ativo (atualmente suporta um jogo selecionado de cada vez).
  String? get _activeGameFilter {
    if (selectedGameFilters.isEmpty) return null;
    return _gameSlugByIndex[selectedGameFilters.first];
  }

  // Repropaga as alterações do PlayerPresenceController para o DiscoverScreen.
  void _onPresenceChanged() {
    _safeNotify();
  }

  /// Força uma atualização imediata da localização e da lista de jogadores próximos.
  Future<void> loadNearbyPlayers() async {
    if (_isDisposed) return;
    await _presence.refreshNearbyPlayers();
  }

  /// Posiciona a bottom sheet no tamanho colapsado sem animação (usado no arranque).
  void jumpToCollapsed() {
    if (sheetController.isAttached) sheetController.jumpTo(collapsedSize);
  }

  // Anima a bottom sheet entre o estado colapsado e expandido.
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

  // Fecha a sheet ao focar na barra de pesquisa para dar espaço ao teclado.
  void _onSearchFocusChanged() {
    if (searchFocusNode.hasFocus) closeSheet();
    _safeNotify();
  }

  // Sincroniza o estado visual expandido/colapsado e o último tamanho da sheet.
  void _onSheetChanged() {
    if (!sheetController.isAttached) return;
    lastSheetSize = sheetController.size;
    final expanded = sheetController.size > (collapsedSize + 0.02);
    if (expanded != isSheetExpanded) {
      isSheetExpanded = expanded;
      _safeNotify();
    }
  }

  /// Alterna um filtro de jogo, fecha a sheet e notifica o controller de presença.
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

  /// Abre ou recolhe o painel superior de pesquisa e filtros.
  void toggleTopPanel() {
    closeSheet();
    isTopExpanded = !isTopExpanded;
    _safeNotify();
  }

  /// Liga (`availableToPlay`) ou desliga (`offline`) a disponibilidade a partir do Discover
  /// e abre a sheet automaticamente quando ativado com sucesso.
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

  // Evita chamar notifyListeners após o controller ser descartado.
  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    // Remove o listener do singleton para não vazar referências ao destruir a tela.
    _presence.removeListener(_onPresenceChanged);
    sheetController.removeListener(_onSheetChanged);
    searchFocusNode.removeListener(_onSearchFocusChanged);
    sheetController.dispose();
    searchFocusNode.dispose();
    super.dispose();
  }
}