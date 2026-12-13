// Liga o AppPollingManager ao ciclo de vida da app: pausa o polling quando a app
// vai para segundo plano e retoma quando volta.
import 'package:flutter/widgets.dart';
import 'app_polling_manager.dart';

class PollingLifecycleHelper with WidgetsBindingObserver {
  PollingLifecycleHelper._();
  static final PollingLifecycleHelper instance = PollingLifecycleHelper._();

  bool _attached = false;

  void attach() {
    if (_attached) return;
    WidgetsBinding.instance.addObserver(this);
    _attached = true;
  }

  void detach() {
    if (!_attached) return;
    WidgetsBinding.instance.removeObserver(this);
    _attached = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    AppPollingManager.instance.didChangeAppLifecycleState(state);
  }
}