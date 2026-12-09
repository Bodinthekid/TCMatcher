/// Representa o estado da relação entre o utilizador autenticado e outro jogador.
enum ConnectionRelationStatus {
  none,
  pendingSent,
  pendingReceived,
  accepted;

  /// Converte a string devolvida pela API (`NONE`, `PENDING_SENT`,
  /// `PENDING_RECEIVED`, `ACCEPTED`) no respetivo valor do enum.
  static ConnectionRelationStatus fromApi(String? value) {
    switch ((value ?? '').toUpperCase()) {
      case 'ACCEPTED':
        return ConnectionRelationStatus.accepted;
      case 'PENDING_SENT':
        return ConnectionRelationStatus.pendingSent;
      case 'PENDING_RECEIVED':
        return ConnectionRelationStatus.pendingReceived;
      default:
        return ConnectionRelationStatus.none;
    }
  }
}

/// Dados resumidos de um jogador que já está conectado com o utilizador alvo.
class ConnectedPlayerItem {
  final int connectionId;
  final int userId;
  final String name;
  final String username;
  final String? avatarUrl;
  final String bio;

  const ConnectedPlayerItem({
    required this.connectionId,
    required this.userId,
    required this.name,
    required this.username,
    this.avatarUrl,
    this.bio = '',
  });

  /// Cria uma instância a partir de um item JSON devolvido por `/api/connections/user/:userId`.
  factory ConnectedPlayerItem.fromJson(Map<String, dynamic> json) {
    final rawName = (json['name'] ?? 'Player').toString().trim();
    final rawUsername = (json['username'] ?? '').toString().trim();

    // Garante um `@username` limpo mesmo que o utilizador ainda não tenha username definido.
    final cleanUsername = rawUsername.isNotEmpty
        ? rawUsername.replaceFirst('@', '')
        : rawName.toLowerCase().replaceAll(RegExp(r'\s+'), '');

    return ConnectedPlayerItem(
      connectionId:
          int.tryParse(json['connection_id']?.toString() ?? '0') ?? 0,
      userId:
          int.tryParse((json['id'] ?? json['user_id'])?.toString() ?? '0') ?? 0,
      name: rawName,
      username: cleanUsername,
      avatarUrl: json['avatar_url']?.toString(),
      bio: (json['bio'] ?? '').toString(),
    );
  }
}

/// Representa um pedido de conexão recebido e ainda pendente de resposta.
class PendingConnectionRequestItem {
  final int connectionId;
  final int userId;
  final String name;
  final String username;
  final String? avatarUrl;

  const PendingConnectionRequestItem({
    required this.connectionId,
    required this.userId,
    required this.name,
    required this.username,
    this.avatarUrl,
  });

  /// Cria uma instância a partir de um item JSON devolvido por `/api/connections/me/pending`.
  factory PendingConnectionRequestItem.fromJson(Map<String, dynamic> json) {
    final rawName = (json['name'] ?? 'Player').toString().trim();
    final rawUsername = (json['username'] ?? '').toString().trim();
    final cleanUsername = rawUsername.isNotEmpty
        ? rawUsername.replaceFirst('@', '')
        : rawName.toLowerCase().replaceAll(RegExp(r'\s+'), '');

    return PendingConnectionRequestItem(
      connectionId:
          int.tryParse(json['connection_id']?.toString() ?? '0') ?? 0,
      userId:
          int.tryParse((json['user_id'] ?? json['id'])?.toString() ?? '0') ?? 0,
      name: rawName,
      username: cleanUsername,
      avatarUrl: json['avatar_url']?.toString(),
    );
  }
}

/// Resumo das conexões de um utilizador, incluindo contagem, lista e relação atual.
class UserConnectionsSummary {
  final int connectionsCount;
  final ConnectionRelationStatus relationStatus;
  final int? relationConnectionId;
  final List<ConnectedPlayerItem> connections;

  const UserConnectionsSummary({
    required this.connectionsCount,
    required this.relationStatus,
    this.relationConnectionId,
    required this.connections,
  });
}