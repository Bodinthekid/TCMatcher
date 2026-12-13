// Autenticação (login, registo de jogador/loja, logout e login automático).
// Guarda a sessão (token JWT + dados do utilizador) através do AuthService e
// diz ao resto da app que tipo de conta está ligado (PLAYER ou STORE).
import 'package:flutter/material.dart';
import '../../services/shared/app_polling_manager.dart';
import '../../services/shared/auth_services.dart';
import '../player/match_controller.dart';
import '../player/matchmaking_controller.dart';
import '../player/player_presence_controller.dart';

class AuthController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _accountType;
  String? get accountType => _accountType ?? AuthService.currentAccountType;

  static int? get currentUserId => AuthService.currentUserId;
  static String? get currentToken => AuthService.currentToken;
  String? get token => AuthService.currentToken;

  bool get isAuthenticated =>
      token != null &&
      token!.isNotEmpty &&
      (accountType == 'PLAYER' || accountType == 'STORE');

  void _clearLocalState() {
    _accountType = null;
  }

  Future<bool> _runAction(
    Future<void> Function() action, {
    bool clearOnFail = false,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      if (clearOnFail) _clearLocalState();
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> registerPlayer({
    required String name,
    required String email,
    required String password,
  }) =>
      _runAction(
        () => AuthService.registerPlayerAPI(
          name: name,
          email: email,
          password: password,
        ),
      );

  Future<bool> registerStore({
    required String storeName,
    required String email,
    required String password,
    required String address,
  }) =>
      _runAction(
        () => AuthService.registerStoreAPI(
          storeName: storeName,
          email: email,
          password: password,
          address: address,
        ),
      );

  Future<bool> loginUser({
    required String email,
    required String password,
  }) {
    _clearLocalState();
    return _runAction(() async {
      final data = await AuthService.loginAPI(
        email: email,
        password: password,
      );
      final user = data['user'];
      final type = user is Map ? user['account_type'] : null;
      final receivedToken = data['token'];
      if (user is! Map) {
        throw Exception('Invalid authentication response.');
      }
      if (type != 'PLAYER' && type != 'STORE') {
        throw Exception('Unknown account type.');
      }
      if (receivedToken is! String || receivedToken.isEmpty) {
        throw Exception('Authentication token not received from the server.');
      }
      _accountType = type as String;
    }, clearOnFail: true);
  }

  Future<bool> tryAutoLogin() => _runAction(() async {
        final restored = await AuthService.restoreSession();
        final type = AuthService.currentAccountType;
        final savedToken = AuthService.currentToken;
        if (!restored ||
            savedToken == null ||
            savedToken.isEmpty ||
            (type != 'PLAYER' && type != 'STORE')) {
          await AuthService.clearSession();
          throw Exception('Invalid session.');
        }
        _accountType = type;
      }, clearOnFail: true);

  static Future<void> performFullLogout() async {
    AppPollingManager.instance.stopAll(clearCallbacks: true);
    PlayerPresenceController.instance.reset();
    MatchController.instance.reset();
    MatchmakingController.instance.reset();
    await AuthService.clearSession();
  }

  Future<void> logout() async {
    await performFullLogout();
    _clearLocalState();
    _errorMessage = null;
    notifyListeners();
  }
}
