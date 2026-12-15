import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/player/match_preferences_model.dart';
import '../../models/player/matchmaking_models.dart';
import '../../services/player/connection_service.dart';
import 'connection_controller.dart';
import '../../services/player/matchmaking_service.dart';
import 'match_controller.dart';

class MatchmakingController extends ChangeNotifier {
  static final MatchmakingController instance = MatchmakingController();

  final MatchmakingService _service;
  MatchPreferencesModel _preferences = const MatchPreferencesModel();
  bool _isUpdating = false;

  MatchmakingController({MatchmakingService? service})
      : _service = service ?? MatchmakingService();

  MatchPreferencesModel get preferences => _preferences;
  bool get isUpdating => _isUpdating;

  // ---------------------------------------------------------------------------
  // Formatos e jogos
  // ---------------------------------------------------------------------------

  List<GameFormat> _formats = [];
  bool _formatsLoaded = false;

  List<GameFormat> get formats => _formats;

  List<MatchmakingGame> get games {
    final seen = <int>{};
    final result = <MatchmakingGame>[];
    for (final f in _formats) {
      if (seen.add(f.gameId)) {
        result.add(MatchmakingGame(id: f.gameId, name: f.gameName));
      }
    }
    return result;
  }

  List<GameFormat> formatsForGame(int gameId) =>
      _formats.where((f) => f.gameId == gameId).toList();

  GameFormat? get selectedFormat => _preferences.formatId == null
      ? null
      : _formats.where((f) => f.id == _preferences.formatId).firstOrNull;

  String get selectedGameName =>
      games.where((g) => g.id == _preferences.gameId).firstOrNull?.name ??
      'Choose a game';

  Future<void> loadFormats({bool force = false}) async {
    if (_formatsLoaded && !force) return;
    try {
      _formats = await _service.fetchFormats();
      _formatsLoaded = true;
      notifyListeners();
    } catch (_) {
      // Sem formatos: os filtros ficam com o jogo padrão.
    }
  }

  // ---------------------------------------------------------------------------
  // Preferências (filtros)
  // ---------------------------------------------------------------------------

  Future<void> updateDistance(int km) async {
    _preferences = _preferences.copyWith(distanceKm: km);
    await _afterFiltersChanged();
  }

  Future<void> updateStartTime(StartTimeOption option) async {
    _preferences = _preferences.copyWith(startTime: option);
    await _afterFiltersChanged(reloadCandidates: false);
  }

  Future<void> updatePlayStyle(PlayStyleOption option) async {
    _preferences = _preferences.copyWith(playStyle: option);
    await _afterFiltersChanged();
  }

  Future<void> updateGame(int gameId) async {
    if (gameId == _preferences.gameId) return;
    MatchController.instance.clearTable();
    _preferences = _preferences.copyWith(gameId: gameId, clearFormat: true);
    await _afterFiltersChanged();
  }

  Future<void> updateFormat(int? formatId) async {
    if (formatId != _preferences.formatId) MatchController.instance.clearTable();
    _preferences = formatId == null
        ? _preferences.copyWith(clearFormat: true)
        : _preferences.copyWith(formatId: formatId);
    await _afterFiltersChanged();
  }

  Future<void> _afterFiltersChanged({bool reloadCandidates = true}) async {
    notifyListeners();
    await _sync();
    if (reloadCandidates && _hasSearchedCandidates) {
      await findCandidates();
    }
  }

  Future<void> _sync() async {
    _isUpdating = true;
    notifyListeners();
    await _service.savePreferences(_preferences);
    _isUpdating = false;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Lista de jogadores disponíveis
  // ---------------------------------------------------------------------------

  List<MatchmakingPlayer> _candidates = [];
  bool _isLoadingCandidates = false;
  bool _hasSearchedCandidates = false;
  bool _needsLocation = false;
  String? _candidatesError;

  List<MatchmakingPlayer> get candidates => _candidates;
  bool get isLoadingCandidates => _isLoadingCandidates;
  bool get hasSearchedCandidates => _hasSearchedCandidates;
  bool get needsLocation => _needsLocation;
  String? get candidatesError => _candidatesError;

  MatchmakingPlayer? get strongMatch {
    final best = _candidates.firstOrNull;
    return (best != null && (best.fit ?? 0) >= 70) ? best : null;
  }

  Future<void> findCandidates() async {
    if (_isLoadingCandidates) return;
    _isLoadingCandidates = true;
    _hasSearchedCandidates = true;
    _candidatesError = null;
    _needsLocation = false;
    notifyListeners();

    try {
      _candidates = await _service.fetchCandidates(_preferences);
    } on MatchmakingLocationRequired catch (e) {
      _candidates = [];
      _needsLocation = true;
      _candidatesError = e.message;
    } catch (e) {
      _candidates = [];
      _candidatesError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoadingCandidates = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Busca de jogadores (nome ou @username)
  // ---------------------------------------------------------------------------

  Timer? _searchDebounce;
  int _searchRequestId = 0;
  String _searchQuery = '';
  List<MatchmakingPlayer> _searchResults = [];
  bool _isSearching = false;
  String? _searchError;

  String get searchQuery => _searchQuery;
  bool get isSearchActive => _searchQuery.trim().isNotEmpty;
  List<MatchmakingPlayer> get searchResults => _searchResults;
  bool get isSearching => _isSearching;
  String? get searchError => _searchError;

  void onSearchChanged(String value) {
    _searchQuery = value;
    _searchDebounce?.cancel();

    final clean = value.trim().replaceFirst(RegExp(r'^@+'), '');
    if (clean.length < 2) {
      _searchRequestId++;
      _searchResults = [];
      _isSearching = false;
      _searchError = null;
      notifyListeners();
      return;
    }

    _isSearching = true;
    _searchError = null;
    notifyListeners();
    _searchDebounce = Timer(
      const Duration(milliseconds: 400),
      () => _runSearch(clean),
    );
  }

  Future<void> _runSearch(String query) async {
    final requestId = ++_searchRequestId;
    try {
      final results = await _service.searchPlayers(query);
      if (requestId != _searchRequestId) return;
      _searchResults = results;
      _searchError = null;
    } catch (e) {
      if (requestId != _searchRequestId) return;
      _searchResults = [];
      _searchError = e.toString().replaceFirst('Exception: ', '');
    }
    _isSearching = false;
    notifyListeners();
  }

  void clearSearch() => onSearchChanged('');

  // ---------------------------------------------------------------------------
  // Conexões
  // ---------------------------------------------------------------------------

  final Set<int> _connectionRequested = {};
  final Set<int> _connectionSending = {};

  bool isConnectionRequested(int userId) => _connectionRequested.contains(userId);
  bool isConnectionSending(int userId) => _connectionSending.contains(userId);

  Future<String?> sendConnectionRequest(int userId) async {
    if (_connectionSending.contains(userId)) return null;
    _connectionSending.add(userId);
    notifyListeners();
    try {
      await ConnectionService.sendConnectionRequest(userId);
      _connectionRequested.add(userId);
      ConnectionController.notifyChanged();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      _connectionSending.remove(userId);
      notifyListeners();
    }
  }

  void reset() {
    _searchDebounce?.cancel();
    _searchRequestId++;
    _searchQuery = '';
    _searchResults = [];
    _isSearching = false;
    _searchError = null;
    _candidates = [];
    _isLoadingCandidates = false;
    _hasSearchedCandidates = false;
    _needsLocation = false;
    _candidatesError = null;
    _connectionRequested.clear();
    _connectionSending.clear();
    _preferences = const MatchPreferencesModel();
    notifyListeners();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
