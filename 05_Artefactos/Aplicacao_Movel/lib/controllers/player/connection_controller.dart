import 'package:flutter/material.dart';
import '../../models/player/connection_models.dart';
import '../../services/player/connection_service.dart';
import '../../services/shared/auth_services.dart';

/// Controlador (`ChangeNotifier`) responsável pelo estado e pelas ações
/// de conexões de jogadores (lista de conectados, contagem, pedidos pendentes
/// e relação com outro jogador).
class ConnectionController extends ChangeNotifier {
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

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

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Carrega as conexões de `userId` (e, se for o utilizador autenticado,
  /// também carrega os pedidos pendentes recebidos).
  Future<void> loadConnectionsForUser(
    int userId, {
    bool includePendingForCurrentUser = false,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final summary = await ConnectionService.getUserConnections(userId);
      _connectionsCount = summary.connectionsCount;
      _connections = summary.connections;
      _relationStatus = summary.relationStatus;
      _relationConnectionId = summary.relationConnectionId;

      if (includePendingForCurrentUser &&
          AuthService.currentUserId != null &&
          AuthService.currentUserId == userId) {
        _pendingRequests = await ConnectionService.getMyPendingRequests();
      }
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Envia um pedido de conexão para `targetUserId` e atualiza o estado da relação.
  Future<bool> sendRequest(int targetUserId) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await ConnectionService.sendConnectionRequest(targetUserId);
      final apiStatus = (data['status'] ?? '').toString().toUpperCase();
      final connId = int.tryParse(data['connection_id']?.toString() ?? '');

      if (connId != null) {
        _relationConnectionId = connId;
      }

      if (apiStatus == 'ACCEPTED') {
        _relationStatus = ConnectionRelationStatus.accepted;
        await loadConnectionsForUser(targetUserId);
      } else {
        _relationStatus = ConnectionRelationStatus.pendingSent;
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Aceita (`accept: true`) ou recusa (`accept: false`) um pedido pendente
  /// e atualiza as listas/contadores do utilizador autenticado.
  Future<bool> respondToRequest(
    int connectionId, {
    required bool accept,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await ConnectionService.respondRequest(connectionId, accept: accept);

      final currentUserId = AuthService.currentUserId;
      if (currentUserId != null) {
        await loadConnectionsForUser(
          currentUserId,
          includePendingForCurrentUser: true,
        );
      } else {
        _pendingRequests = _pendingRequests
            .where((item) => item.connectionId != connectionId)
            .toList();
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Remove uma conexão existente ou cancela um pedido pendente com `targetUserId`.
  Future<bool> removeConnection(int targetUserId) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await ConnectionService.removeConnection(targetUserId);
      _relationStatus = ConnectionRelationStatus.none;
      _relationConnectionId = null;

      _connections =
          _connections.where((player) => player.userId != targetUserId).toList();
      _connectionsCount = _connections.length;
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}