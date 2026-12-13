import 'package:flutter/material.dart';
import '../../models/store/store_profile_data.dart';
import '../../services/shared/auth_services.dart';
import '../../services/store/store_service.dart';

/// Perfil de uma loja vindo do servidor.
/// `storeUserId == null` → a loja da sessão (GET /stores/me).
class StoreProfileController extends ChangeNotifier {
  final int? storeUserId;

  /// Última versão da minha loja (mostra logo ao voltar à aba).
  static StoreProfileData? _cachedMine;

  late StoreProfileData store;
  bool isLoading = false;
  String? error;
  bool _disposed = false;

  StoreProfileController({this.storeUserId, StoreProfileData? initialData}) {
    store = initialData ??
        (storeUserId == null ? _cachedMine : null) ??
        StoreProfileData.placeholder(name: storeUserId == null ? (AuthService.currentUserName ?? 'Store') : 'Store');
    load();
  }

  bool get isOwnStore => storeUserId == null || store.isOwnStore;
  bool get hasData => store.userId != null;

  Future<void> load() async {
    isLoading = true;
    error = null;
    _notify();
    try {
      final data = storeUserId == null
          ? await StoreService.fetchMyStore()
          : await StoreService.fetchStoreProfile(storeUserId!);
      store = data;
      if (storeUserId == null) _cachedMine = data;
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading = false;
      _notify();
    }
  }

  /// Depois de editar (o ecrã de edição já guardou no servidor).
  void apply(StoreProfileData updated) {
    store = updated;
    if (storeUserId == null) {
      _cachedMine = updated;
      // Mantém o nome da sessão igual ao da loja (usado na comunidade, etc.).
      if (updated.name.trim().isNotEmpty) AuthService.currentUserName = updated.name;
    }
    _notify();
  }

  /// Avalia esta loja. Devolve null se correu bem, senão a mensagem de erro.
  Future<({bool ok, String message})> rate(int stars, String comment) async {
    final id = store.userId;
    if (id == null) return (ok: false, message: 'Store not loaded yet.');
    try {
      final msg = await StoreService.rateStore(id, stars: stars, comment: comment);
      await load();
      return (ok: true, message: msg);
    } catch (e) {
      return (ok: false, message: e.toString().replaceFirst('Exception: ', ''));
    }
  }

  static void clearCache() => _cachedMine = null;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
