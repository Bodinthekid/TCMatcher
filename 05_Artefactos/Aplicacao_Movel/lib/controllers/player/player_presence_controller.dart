// Presença do jogador (Online / Available to play / Offline). Ao ficar disponível,
// lê o GPS, envia a localização aproximada (PUT /api/players/me/location) e vai
// buscar os jogadores por perto (GET /api/players/nearby). Singleton partilhado pela app.
import 'dart:async';
import 'package:flutter/widgets.dart';

import '../../models/player/nearby_player_model.dart';
import '../../services/player/nearby_player_service.dart';
import '../../services/player/player_service.dart';

enum PlayerPresenceStatus {
  availableToPlay,
  online,
  offline,
}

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
  final int _radiusMeters = 5000;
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

  bool get isDiscoverable => _status != PlayerPresenceStatus.offline;
  bool get isAvailableToPlay => _status == PlayerPresenceStatus.availableToPlay;

  int _statusIdFor(PlayerPresenceStatus status) {
    switch (status) {
      case PlayerPresenceStatus.online:
        return 1;
      case PlayerPresenceStatus.availableToPlay:
        return 2;
      case PlayerPresenceStatus.offline:
        return 3;
    }
  }

  String _presenceModeFor(PlayerPresenceStatus status) {
    switch (status) {
      case PlayerPresenceStatus.availableToPlay:
        return 'available_to_play';
      case PlayerPresenceStatus.online:
        return 'online';
      case PlayerPresenceStatus.offline:
        return 'offline';
    }
  }

  void syncFromProfileMap(Map<String, dynamic> profile) {
    final rawCode = (profile['presence_status_code'] ??
            profile['presence_status_name'] ??
            profile['presence_status_id'] ??
            '')
        .toString()
        .trim()
        .toUpperCase();

    PlayerPresenceStatus? resolved;
    if (rawCode == '1' || rawCode == 'ONLINE') {
      resolved = PlayerPresenceStatus.online;
    } else if (rawCode == '2' ||
        rawCode == 'AVAILABLE_TO_PLAY' ||
        rawCode == 'AVAILABLE TO PLAY') {
      resolved = PlayerPresenceStatus.availableToPlay;
    } else if (rawCode == '3' || rawCode == 'OFFLINE') {
      resolved = PlayerPresenceStatus.offline;
    }

    if (resolved != null && resolved != _status) {
      _status = resolved;
      notifyListeners();
    }
  }

  Future<void> _persistStatusToBackend(PlayerPresenceStatus nextStatus) async {
    final statusId = _statusIdFor(nextStatus);
    try {
      await PlayerService.updateMyProfile(presenceStatusId: statusId);
    } catch (_) {}
  }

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
        await _persistStatusToBackend(PlayerPresenceStatus.offline);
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
        presenceMode: _presenceModeFor(nextStatus),
      );
      await _persistStatusToBackend(nextStatus);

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
        presenceMode: _presenceModeFor(_status),
      );
      if (!isDiscoverable) return;

      final players = await NearbyPlayerService.fetchNearbyPlayers(
        radiusMeters: _radiusMeters,
        game: _gameFilter,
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

  void reset() {
    _stopSyncTimer();
    _pausedForBackground = false;
    _isRefreshing = false;
    _isUpdating = false;
    _isLoadingPlayers = false;
    _status = PlayerPresenceStatus.offline;
    _nearbyPlayers = const [];
    _gameFilter = null;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final goingToBackground = state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached;

    if (goingToBackground) {
      if (_status == PlayerPresenceStatus.online) {
        _stopSyncTimer();
        _pausedForBackground = true;
        unawaited(NearbyPlayerService.stopSharingLocation().catchError((_) {}));
      }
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
