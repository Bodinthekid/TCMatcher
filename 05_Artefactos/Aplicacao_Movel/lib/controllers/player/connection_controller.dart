// Estado das conexões entre jogadores (amizades): pedidos pendentes, aceitar/recusar,
// remover e enviar pedidos. Fala com a API através do ConnectionService (/api/connections).
import 'package:flutter/material.dart';
import '../../models/player/connection_models.dart';
import '../../services/player/connection_service.dart';
import '../../services/shared/auth_services.dart';

class ConnectionController extends ChangeNotifier {
  /// Avisa todos os ecrãs abertos (ex.: o Perfil, que fica vivo na barra de
  /// baixo) de que uma conexão mudou, para recarregarem a lista e o contador.
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);
  static void notifyChanged() => changes.value++;

  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _disposed = false;
  String? _errorMessage;

  /// Só a resposta do pedido mais recente é aplicada (evita que uma resposta
  /// antiga e lenta apague uma conexão acabada de gravar).
  int _loadSeq = 0;

  int _connectionsCount = 0;
  List<ConnectedPlayerItem> _connections = [];
  List<PendingConnectionRequestItem> _pendingRequests = [];
  ConnectionRelationStatus _relationStatus = ConnectionRelationStatus.none;
  int? _relationConnectionId;

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  int get connectionsCount => _connectionsCount;
  List<ConnectedPlayerItem> get connections => List.unmodifiable(_connections);
  List<PendingConnectionRequestItem> get pendingRequests =>
      List.unmodifiable(_pendingRequests);
  int get pendingCount => _pendingRequests.length;
  ConnectionRelationStatus get relationStatus => _relationStatus;
  int? get relationConnectionId => _relationConnectionId;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    _notify();
  }

  void toggleLocalRequest() {
    _relationStatus = _relationStatus == ConnectionRelationStatus.pendingSent
        ? ConnectionRelationStatus.none
        : ConnectionRelationStatus.pendingSent;
    _notify();
  }

  Future<void> loadConnectionsForUser(
    int userId, {
    bool includePendingForCurrentUser = false,
  }) async {
    final seq = ++_loadSeq;
    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      final summary = await ConnectionService.getUserConnections(userId);
      final pending = includePendingForCurrentUser && AuthService.currentUserId == userId
          ? await ConnectionService.getMyPendingRequests()
          : null;
      if (seq != _loadSeq) return; // entretanto chegou um pedido mais novo
      _connectionsCount = summary.connectionsCount;
      _connections = summary.connections;
      _relationStatus = summary.relationStatus;
      _relationConnectionId = summary.relationConnectionId;
      if (pending != null) _pendingRequests = pending;
    } catch (e) {
      if (seq == _loadSeq) _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (seq == _loadSeq) {
        _isLoading = false;
        _notify();
      }
    }
  }

  Future<bool> sendRequest(int targetUserId) async {
    if (_isSubmitting) return false; // ignora toques repetidos
    _isSubmitting = true;
    _errorMessage = null;
    _notify();

    try {
      final data = await ConnectionService.sendConnectionRequest(targetUserId);
      final apiStatus = (data['status'] ?? '').toString().toUpperCase();
      final connId = int.tryParse(data['connection_id']?.toString() ?? '');
      if (connId != null) _relationConnectionId = connId;

      if (apiStatus == 'ACCEPTED') {
        _relationStatus = ConnectionRelationStatus.accepted;
        await loadConnectionsForUser(targetUserId);
      } else {
        _relationStatus = ConnectionRelationStatus.pendingSent;
      }
      notifyChanged();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isSubmitting = false;
      _notify();
    }
  }

  Future<bool> respondToRequest(
    int connectionId, {
    required bool accept,
    int? reloadUserId,
  }) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    _errorMessage = null;
    _notify();

    try {
      await ConnectionService.respondRequest(connectionId, accept: accept);
      // Sai logo da lista de pendentes (a seguir recarrega do servidor)
      _pendingRequests =
          _pendingRequests.where((i) => i.connectionId != connectionId).toList();
      notifyChanged();

      final targetId = reloadUserId ?? AuthService.currentUserId;
      if (targetId != null) {
        await loadConnectionsForUser(
          targetId,
          includePendingForCurrentUser: targetId == AuthService.currentUserId,
        );
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isSubmitting = false;
      _notify();
    }
  }

  Future<bool> removeConnection(int targetUserId) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    _errorMessage = null;
    _notify();

    try {
      await ConnectionService.removeConnection(targetUserId);
      _relationStatus = ConnectionRelationStatus.none;
      _relationConnectionId = null;
      _connections = _connections.where((p) => p.userId != targetUserId).toList();
      _connectionsCount = _connections.length;
      notifyChanged();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isSubmitting = false;
      _notify();
    }
  }
}
