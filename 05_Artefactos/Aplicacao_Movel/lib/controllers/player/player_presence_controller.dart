import 'dart:async';
import 'package:flutter/widgets.dart';

import '../../models/player/nearby_player_model.dart';
import '../../services/player/nearby_player_service.dart';

/// Estados de presença suportados no perfil e na descoberta de jogadores.
enum PlayerPresenceStatus {
  availableToPlay,
  online,
  offline,
}

/// Controlador partilhado da presença e geolocalização aproximada do jogador.
/// - [PlayerPresenceStatus.availableToPlay]: partilha localização e recebe
///   solicitações de match, mantendo a atualização ativa mesmo com a app em
///   segundo plano.
/// - [PlayerPresenceStatus.online]: partilha localização e recebe solicitações
///   enquanto a app está ativa em primeiro plano; ao ir para segundo plano,
///   remove/pausa a partilha ativa.
/// - [PlayerPresenceStatus.offline]: encerra a partilha (`DELETE /players/me/location`)
///   e desativa a descoberta.
class PlayerPresenceController extends ChangeNotifier
    with WidgetsBindingObserver {
  PlayerPresenceController._();

  static final PlayerPresenceController instance =
      PlayerPresenceController._();

  static const Duration _syncInterval = Duration(seconds: 25);

  PlayerPresenceStatus _status = PlayerPresenceStatus.offline;
  List<NearbyPlayerModel> _nearbyPlayers = const [];
  bool _isUpdating = false;
  bool _isLoadingPlayers = false;
  String? _errorMessage;
  int _radiusMeters = 5000;
  String? _gameFilter;

  Timer? _syncTimer;
  bool _observerRegistered = false;
  bool _pausedForBackground = false;
  bool _isRefreshing = false;

  PlayerPresenceStatus get status => _status;
  List<NearbyPlayerModel> get nearbyPlayers => _nearbyPlayers;
  bool get isUpdating => _isUpdating;
  bool get isLoadingPlayers => _isLoadingPlayers;
  String? get errorMessage => _errorMessage;
  int get radiusMeters => _radiusMeters;

  /// Verdadeiro quando o jogador está visível para localização/matches
  /// (`availableToPlay` ou `online`).
  bool get isDiscoverable => _status != PlayerPresenceStatus.offline;

  /// Verdadeiro especificamente quando o estado é `availableToPlay`.
  bool get isAvailableToPlay => _status == PlayerPresenceStatus.availableToPlay;

  /// Regista o observador do ciclo de vida da app uma única vez.
  void ensureLifecycleObserver() {
    if (_observerRegistered) return;
    WidgetsBinding.instance.addObserver(this);
    _observerRegistered = true;
  }

  void setGameFilter(String? game) {
    final normalized = (game == null || game.trim().isEmpty)
        ? null
        : game.trim().toLowerCase();
    if (_gameFilter == normalized) return;
    _gameFilter = normalized;
    notifyListeners();

    if (isDiscoverable) {
      unawaited(refreshNearbyPlayers());
    }
  }

  /// Altera o estado do jogador para `availableToPlay`, `online` ou `offline`.
  Future<bool> setStatus(PlayerPresenceStatus nextStatus) async {
    if (_isUpdating) return false;

    ensureLifecycleObserver();
    _errorMessage = null;
    _isUpdating = true;
    notifyListeners();

    if (nextStatus == PlayerPresenceStatus.offline) {
      _stopSyncTimer();
      _pausedForBackground = false;
      _status = PlayerPresenceStatus.offline;
      _nearbyPlayers = const [];
      _isLoadingPlayers = false;

      try {
        await NearbyPlayerService.stopSharingLocation();
        _isUpdating = false;
        notifyListeners();
        return true;
      } catch (e) {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isUpdating = false;
        notifyListeners();
        return false;
      }
    }

    try {
      final position = await NearbyPlayerService.getCurrentPosition();

      await NearbyPlayerService.updateMyLocation(
        lat: position.latitude,
        lon: position.longitude,
        game: _gameFilter,
      );

      _status = nextStatus;
      _pausedForBackground = false;
      _isUpdating = false;
      notifyListeners();

      await refreshNearbyPlayers();
      _startSyncTimer();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isUpdating = false;
      notifyListeners();
      return false;
    }
  }

  /// Atualiza a posição no backend e busca jogadores próximos.
  Future<void> refreshNearbyPlayers() async {
    if (!isDiscoverable || _isRefreshing) return;

    _isRefreshing = true;
    _isLoadingPlayers = true;
    notifyListeners();

    try {
      final position = await NearbyPlayerService.getCurrentPosition();
      if (!isDiscoverable) return;

      await NearbyPlayerService.updateMyLocation(
        lat: position.latitude,
        lon: position.longitude,
        game: _gameFilter,
      );
      if (!isDiscoverable) return;

      final players = await NearbyPlayerService.fetchNearbyPlayers(
        radiusMeters: _radiusMeters,
      );
      if (!isDiscoverable) return;

      _nearbyPlayers = players;
      _errorMessage = null;
    } catch (e) {
      if (!isDiscoverable) return;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isRefreshing = false;
      _isLoadingPlayers = false;
      notifyListeners();
    }
  }

  void _startSyncTimer() {
    _stopSyncTimer();
    _syncTimer = Timer.periodic(_syncInterval, (_) {
      if (isDiscoverable && !_isRefreshing) {
        unawaited(refreshNearbyPlayers());
      }
    });
  }

  void _stopSyncTimer() {
    _syncTimer?.cancel();
    _syncTimer = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final goingToBackground = state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached;

    if (goingToBackground) {
      // Se estiver apenas `online`, não mantém partilha ativa em segundo plano.
      if (_status == PlayerPresenceStatus.online) {
        _stopSyncTimer();
        _pausedForBackground = true;
        unawaited(NearbyPlayerService.stopSharingLocation().catchError((_) {}));
      }
      // Se estiver em `availableToPlay`, mantém o timer/partilha em segundo plano.
    } else if (state == AppLifecycleState.resumed) {
      if (_status == PlayerPresenceStatus.online && _pausedForBackground) {
        _pausedForBackground = false;
        unawaited(setStatus(PlayerPresenceStatus.online));
      } else if (_status == PlayerPresenceStatus.availableToPlay) {
        unawaited(refreshNearbyPlayers());
        _startSyncTimer();
      }
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }
}