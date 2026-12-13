// Gestor central de "polling" (atualizações periódicas): chat a cada 2 s,
// comunidades a cada 5 s e estado geral a cada 8 s. Os ecrãs registam callbacks
// com uma chave e o gestor pára tudo quando a app vai para segundo plano.
import 'dart:async';
import 'package:flutter/widgets.dart';

typedef PollCallback = Future<void> Function();

class AppPollingManager {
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

  void setChatCallback(String key, PollCallback callback, {bool autoStart = false}) {
    _chatCallbacks[key] = callback;
    if (autoStart) startChatPolling();
  }

  void removeChatCallback(String key) {
    _chatCallbacks.remove(key);
    if (_chatCallbacks.isEmpty) stopChatPolling();
  }

  void setCommunitiesCallback(String key, PollCallback callback, {bool autoStart = true}) {
    _communitiesCallbacks[key] = callback;
    if (autoStart) startCommunitiesPolling();
  }

  void removeCommunitiesCallback(String key) {
    _communitiesCallbacks.remove(key);
    if (_communitiesCallbacks.isEmpty) stopCommunitiesPolling();
  }

  void setEventsCallback(String key, PollCallback callback, {bool autoStart = true}) {
    _eventsCallbacks[key] = callback;
    if (autoStart) startEventsPolling();
  }

  void removeEventsCallback(String key) {
    _eventsCallbacks.remove(key);
    if (_eventsCallbacks.isEmpty) stopEventsPolling();
  }

  void setAppCallback(String key, PollCallback callback, {bool autoStart = true}) {
    _appCallbacks[key] = callback;
    if (autoStart) startAppPolling();
  }

  void removeAppCallback(String key) {
    _appCallbacks.remove(key);
    if (_appCallbacks.isEmpty) stopAppPolling();
  }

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
