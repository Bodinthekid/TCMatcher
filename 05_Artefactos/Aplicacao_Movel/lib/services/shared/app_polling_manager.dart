import 'dart:async';
import 'package:flutter/widgets.dart';

typedef PollCallback = Future<void> Function();

class AppPollingManager with WidgetsBindingObserver {
  AppPollingManager._internal();
  static final AppPollingManager instance = AppPollingManager._internal();

  static const Duration chatInterval = Duration(seconds: 2);
  static const Duration communitiesInterval = Duration(seconds: 5);
  static const Duration appInterval = Duration(seconds: 8);

  final Map<String, PollCallback> _chatCallbacks = {};
  final Map<String, PollCallback> _communitiesCallbacks = {};
  final Map<String, PollCallback> _eventsCallbacks = {};
  final Map<String, PollCallback> _appCallbacks = {};

  Timer? _chatTimer;
  Timer? _communitiesTimer;
  Timer? _eventsTimer;
  Timer? _appTimer;

  bool _chatBusy = false;
  bool _communitiesBusy = false;
  bool _eventsBusy = false;
  bool _appBusy = false;

  bool _isPaused = false;
  bool _observerAttached = false;

  void _ensureObserver() {
    if (_observerAttached) return;
    WidgetsBinding.instance.addObserver(this);
    _observerAttached = true;
  }

  // =========================================================================
  // REGISTO E REMOÇÃO DE CALLBACKS POR CHAVE (ex.: 'player_community', 'events')
  // =========================================================================

  void setChatCallback(String key, PollCallback callback, {bool autoStart = false}) {
    _ensureObserver();
    _chatCallbacks[key] = callback;
    if (autoStart) {
      startChatPolling();
    }
  }

  void removeChatCallback(String key) {
    _chatCallbacks.remove(key);
    if (_chatCallbacks.isEmpty) {
      stopChatPolling();
    }
  }

  void setCommunitiesCallback(String key, PollCallback callback, {bool autoStart = true}) {
    _ensureObserver();
    _communitiesCallbacks[key] = callback;
    if (autoStart) {
      startCommunitiesPolling();
    }
  }

  void removeCommunitiesCallback(String key) {
    _communitiesCallbacks.remove(key);
    if (_communitiesCallbacks.isEmpty) {
      stopCommunitiesPolling();
    }
  }

  void setEventsCallback(String key, PollCallback callback, {bool autoStart = true}) {
    _ensureObserver();
    _eventsCallbacks[key] = callback;
    if (autoStart) {
      startEventsPolling();
    }
  }

  void removeEventsCallback(String key) {
    _eventsCallbacks.remove(key);
    if (_eventsCallbacks.isEmpty) {
      stopEventsPolling();
    }
  }

  void setAppCallback(String key, PollCallback callback, {bool autoStart = true}) {
    _ensureObserver();
    _appCallbacks[key] = callback;
    if (autoStart) {
      startAppPolling();
    }
  }

  void removeAppCallback(String key) {
    _appCallbacks.remove(key);
    if (_appCallbacks.isEmpty) {
      stopAppPolling();
    }
  }

  // =========================================================================
  // 2s: CHAT ATIVO (canais de comunidade e mensagens diretas)
  // =========================================================================

  void startChatPolling() {
    _chatTimer?.cancel();
    if (_isPaused || _chatCallbacks.isEmpty) return;

    _chatTimer = Timer.periodic(chatInterval, (_) async {
      if (_isPaused || _chatBusy || _chatCallbacks.isEmpty) return;
      _chatBusy = true;
      try {
        final snapshot = List<PollCallback>.from(_chatCallbacks.values);
        for (final cb in snapshot) {
          await cb();
        }
      } catch (_) {
        // Silencioso durante o polling em testes
      } finally {
        _chatBusy = false;
      }
    });
  }

  void stopChatPolling() {
    _chatTimer?.cancel();
    _chatTimer = null;
    _chatBusy = false;
  }

  // =========================================================================
  // 5s: COMUNIDADES
  // =========================================================================

  void startCommunitiesPolling() {
    _communitiesTimer?.cancel();
    if (_isPaused || _communitiesCallbacks.isEmpty) return;

    _communitiesTimer = Timer.periodic(communitiesInterval, (_) async {
      if (_isPaused || _communitiesBusy || _communitiesCallbacks.isEmpty) return;
      _communitiesBusy = true;
      try {
        final snapshot = List<PollCallback>.from(_communitiesCallbacks.values);
        for (final cb in snapshot) {
          await cb();
        }
      } catch (_) {
        // Silencioso durante o polling em testes
      } finally {
        _communitiesBusy = false;
      }
    });
  }

  void stopCommunitiesPolling() {
    _communitiesTimer?.cancel();
    _communitiesTimer = null;
    _communitiesBusy = false;
  }

  // =========================================================================
  // 8s: EVENTOS / TORNEIOS
  // =========================================================================

  void startEventsPolling() {
    _eventsTimer?.cancel();
    if (_isPaused || _eventsCallbacks.isEmpty) return;

    _eventsTimer = Timer.periodic(appInterval, (_) async {
      if (_isPaused || _eventsBusy || _eventsCallbacks.isEmpty) return;
      _eventsBusy = true;
      try {
        final snapshot = List<PollCallback>.from(_eventsCallbacks.values);
        for (final cb in snapshot) {
          await cb();
        }
      } catch (_) {
        // Silencioso durante o polling em testes
      } finally {
        _eventsBusy = false;
      }
    });
  }

  void stopEventsPolling() {
    _eventsTimer?.cancel();
    _eventsTimer = null;
    _eventsBusy = false;
  }

  // =========================================================================
  // 8s: ESTADO GERAL DA APP
  // =========================================================================

  void startAppPolling() {
    _appTimer?.cancel();
    if (_isPaused || _appCallbacks.isEmpty) return;

    _appTimer = Timer.periodic(appInterval, (_) async {
      if (_isPaused || _appBusy || _appCallbacks.isEmpty) return;
      _appBusy = true;
      try {
        final snapshot = List<PollCallback>.from(_appCallbacks.values);
        for (final cb in snapshot) {
          await cb();
        }
      } catch (_) {
        // Silencioso durante o polling em testes
      } finally {
        _appBusy = false;
      }
    });
  }

  void stopAppPolling() {
    _appTimer?.cancel();
    _appTimer = null;
    _appBusy = false;
  }

  /// Para todos os timers ativos (mantém callbacks registados, ou limpa tudo se clearCallbacks = true).
  void stopAll({bool clearCallbacks = false}) {
    stopChatPolling();
    stopCommunitiesPolling();
    stopEventsPolling();
    stopAppPolling();

    if (clearCallbacks) {
      _chatCallbacks.clear();
      _communitiesCallbacks.clear();
      _eventsCallbacks.clear();
      _appCallbacks.clear();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final background = state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached;

    if (background) {
      _isPaused = true;
      _chatTimer?.cancel();
      _communitiesTimer?.cancel();
      _eventsTimer?.cancel();
      _appTimer?.cancel();
    } else if (state == AppLifecycleState.resumed) {
      _isPaused = false;
      if (_chatCallbacks.isNotEmpty) startChatPolling();
      if (_communitiesCallbacks.isNotEmpty) startCommunitiesPolling();
      if (_eventsCallbacks.isNotEmpty) startEventsPolling();
      if (_appCallbacks.isNotEmpty) startAppPolling();
    }
  }
}