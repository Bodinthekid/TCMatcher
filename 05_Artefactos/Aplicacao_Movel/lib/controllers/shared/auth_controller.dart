import 'package:flutter/material.dart';
import '../../services/shared/app_polling_manager.dart';
import '../../services/shared/auth_services.dart';

class AuthController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _accountType;
  String? get accountType => _accountType;

  static int? _currentUserId;
  static int? get currentUserId => _currentUserId;

  static String? _token;
  static String? get currentToken => _token;
  String? get token => _token;

  bool get isAuthenticated =>
      _token != null &&
      _token!.isNotEmpty &&
      (_accountType == 'PLAYER' || _accountType == 'STORE');

  void _clearLocalState() {
    _accountType = null;
    _currentUserId = null;
    _token = null;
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
        throw Exception('Resposta de autenticação inválida.');
      }
      if (type != 'PLAYER' && type != 'STORE') {
        throw Exception('Tipo de conta desconhecido.');
      }
      if (receivedToken is! String || receivedToken.isEmpty) {
        throw Exception('Token de autenticação não recebido do servidor.');
      }
      _accountType = type as String;
      _token = receivedToken;
      final rawId = user['id'];
      _currentUserId = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
    }, clearOnFail: true);
  }

  Future<bool> tryAutoLogin() => _runAction(() async {
        final restored = await AuthService.restoreSession();
        final type = AuthService.currentAccountType;
        final token = AuthService.currentToken;
        if (!restored ||
            token == null ||
            token.isEmpty ||
            (type != 'PLAYER' && type != 'STORE')) {
          await AuthService.clearSession();
          throw Exception('Sessão inválida.');
        }
        _token = token;
        _currentUserId = AuthService.currentUserId;
        _accountType = type;
      }, clearOnFail: true);

  Future<void> logout() async {
    AppPollingManager.instance.stopAll(clearCallbacks: true);
    _clearLocalState();
    _errorMessage = null;
    await AuthService.clearSession();
    notifyListeners();
  }
}