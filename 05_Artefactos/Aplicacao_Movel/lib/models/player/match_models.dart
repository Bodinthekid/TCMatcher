/// Jogador dentro de uma partida.
class MatchParticipant {
  final int userId;
  final String name;
  final String? username;
  final String? avatarUrl;

  /// INVITED, ACCEPTED, DECLINED ou LEFT.
  final String status;
  final bool isCreator;
  final bool isMe;

  const MatchParticipant({
    required this.userId,
    required this.name,
    required this.username,
    required this.avatarUrl,
    required this.status,
    required this.isCreator,
    required this.isMe,
  });

  bool get isAccepted => status == 'ACCEPTED';
  bool get isInvited => status == 'INVITED';

  factory MatchParticipant.fromJson(Map<String, dynamic> json) {
    final rawUsername = json['username']?.toString().trim();
    return MatchParticipant(
      userId: _toInt(json['user_id']),
      name: (json['name'] ?? 'Player').toString(),
      username: (rawUsername == null || rawUsername.isEmpty) ? null : rawUsername,
      avatarUrl: json['avatar_url']?.toString(),
      status: (json['status'] ?? '').toString(),
      isCreator: json['is_creator'] == true,
      isMe: json['is_me'] == true,
    );
  }
}

/// Partida ativa do utilizador (convite pendente ou em andamento).
class ActiveMatch {
  final int id;

  /// PENDING ou IN_PROGRESS.
  final String status;

  /// CHALLENGE, SEARCH, QR_CODE ou REMATCH.
  final String origin;
  final int gameId;
  final String gameName;
  final int formatId;
  final String formatName;
  final int minPlayers;
  final int maxPlayers;
  final bool isCompetitive;
  final bool isCreator;

  /// INVITED (ainda não respondi) ou ACCEPTED.
  final String myStatus;
  final DateTime? inviteExpiresAt;
  final DateTime? startedAt;
  final List<MatchParticipant> participants;

  const ActiveMatch({
    required this.id,
    required this.status,
    required this.origin,
    required this.gameId,
    required this.gameName,
    required this.formatId,
    required this.formatName,
    required this.minPlayers,
    required this.maxPlayers,
    required this.isCompetitive,
    required this.isCreator,
    required this.myStatus,
    required this.inviteExpiresAt,
    required this.startedAt,
    required this.participants,
  });

  bool get isPending => status == 'PENDING';
  bool get isInProgress => status == 'IN_PROGRESS';

  /// Convite que recebi e ainda não respondi.
  bool get isIncomingInvite => isPending && myStatus == 'INVITED';

  /// Jogadores ainda na partida (aceites ou à espera de resposta).
  List<MatchParticipant> get activeParticipants =>
      participants.where((p) => p.isAccepted || p.isInvited).toList();

  List<MatchParticipant> get others =>
      activeParticipants.where((p) => !p.isMe).toList();

  int get acceptedCount => participants.where((p) => p.isAccepted).length;

  MatchParticipant? get creator =>
      participants.where((p) => p.isCreator).firstOrNull;

  bool get canStart => isCreator && isPending && acceptedCount >= minPlayers;

  bool get isOneVsOne => maxPlayers <= 2;

  String get title => '$gameName · $formatName';

  String get styleLabel => isCompetitive ? 'Competitive' : 'Casual';

  factory ActiveMatch.fromJson(Map<String, dynamic> json) {
    final game = json['game'] is Map ? Map<String, dynamic>.from(json['game']) : const <String, dynamic>{};
    final format =
        json['format'] is Map ? Map<String, dynamic>.from(json['format']) : const <String, dynamic>{};
    final rawParticipants = json['participants'];

    return ActiveMatch(
      id: _toInt(json['id']),
      status: (json['status'] ?? '').toString(),
      origin: (json['origin'] ?? '').toString(),
      gameId: _toInt(game['id']),
      gameName: (game['name'] ?? '').toString(),
      formatId: _toInt(format['id']),
      formatName: (format['name'] ?? '').toString(),
      minPlayers: _toInt(format['min_players'], fallback: 2),
      maxPlayers: _toInt(format['max_players'], fallback: 2),
      isCompetitive: json['is_competitive'] == true,
      isCreator: json['is_creator'] == true,
      myStatus: (json['my_status'] ?? '').toString(),
      inviteExpiresAt: _toDate(json['invite_expires_at']),
      startedAt: _toDate(json['started_at']),
      participants: rawParticipants is List
          ? rawParticipants
              .whereType<Map>()
              .map((p) => MatchParticipant.fromJson(Map<String, dynamic>.from(p)))
              .toList()
          : const [],
    );
  }
}

int _toInt(dynamic raw, {int fallback = 0}) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse('$raw') ?? fallback;
}

DateTime? _toDate(dynamic raw) {
  if (raw == null) return null;
  return DateTime.tryParse(raw.toString())?.toLocal();
}
