class MatchParticipant {
  final int userId;
  final String name;
  final String? username;
  final String? avatarUrl;
  final String status;
  final bool isCreator;
  final bool isMe;
  final int? reportedWinnerId;
  final bool reportedDraw;
  final DateTime? reportedAt;

  const MatchParticipant({
    required this.userId,
    required this.name,
    required this.username,
    required this.avatarUrl,
    required this.status,
    required this.isCreator,
    required this.isMe,
    this.reportedWinnerId,
    this.reportedDraw = false,
    this.reportedAt,
  });

  bool get isAccepted => status == 'ACCEPTED';
  bool get isInvited => status == 'INVITED';
  bool get hasReported =>
      reportedAt != null || reportedDraw || reportedWinnerId != null;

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
      reportedWinnerId: json['reported_winner_id'] == null
          ? null
          : _toInt(json['reported_winner_id']),
      reportedDraw: json['reported_draw'] == true,
      reportedAt: _toDate(json['reported_at']),
    );
  }
}

/// Loja do mapa sugerida para jogar (a mais perto do ponto médio dos jogadores).
class SuggestedStore {
  final String id;
  final String name;
  final String? address;
  final String? city;
  final double lat;
  final double lon;

  /// Distância aproximada até mim (patamares de 500 m), se partilho localização.
  final int? distanceMeters;

  const SuggestedStore({
    required this.id,
    required this.name,
    this.address,
    this.city,
    required this.lat,
    required this.lon,
    this.distanceMeters,
  });

  String get subtitle {
    final parts = <String>[
      if (address != null && address!.trim().isNotEmpty) address!.trim(),
      if (city != null && city!.trim().isNotEmpty) city!.trim(),
    ];
    final d = distanceMeters;
    if (d != null) parts.add(d < 1000 ? '~$d m' : '~${(d / 1000).toStringAsFixed(1)} km');
    return parts.join(' · ');
  }

  static SuggestedStore? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final name = (json['name'] ?? '').toString();
    if (name.isEmpty) return null;
    return SuggestedStore(
      id: (json['id'] ?? '').toString(),
      name: name,
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      lat: double.tryParse('${json['lat']}') ?? 0,
      lon: double.tryParse('${json['lon']}') ?? 0,
      distanceMeters: json['distance_m'] == null ? null : _toInt(json['distance_m']),
    );
  }
}

class ActiveMatch {
  final int id;
  final String status;
  final String origin;
  final int gameId;
  final String gameName;
  final int formatId;
  final String formatName;
  final int minPlayers;
  final int maxPlayers;
  final bool isCompetitive;
  final bool isCreator;
  final String myStatus;
  final DateTime? inviteExpiresAt;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final DateTime? reportDeadlineAt;
  final int? winnerId;
  final bool isDraw;
  final List<int> ratedUserIds;
  final List<MatchParticipant> participants;

  /// Loja sugerida para jogar (pode ser null).
  final SuggestedStore? suggestedStore;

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
    this.finishedAt,
    this.reportDeadlineAt,
    this.winnerId,
    this.isDraw = false,
    this.ratedUserIds = const [],
    required this.participants,
    this.suggestedStore,
  });

  bool get isPending => status == 'PENDING';
  bool get isInProgress => status == 'IN_PROGRESS';
  bool get isAwaitingResults => status == 'AWAITING_RESULTS';
  bool get isDisputed => status == 'DISPUTED';
  bool get isConfirmed => status == 'CONFIRMED';
  bool get isAwaitingConfirmation => isAwaitingResults || isDisputed;

  bool get isIncomingInvite => isPending && myStatus == 'INVITED';

  List<MatchParticipant> get activeParticipants =>
      participants.where((p) => p.isAccepted || p.isInvited).toList();

  List<MatchParticipant> get acceptedParticipants =>
      participants.where((p) => p.isAccepted).toList();

  List<MatchParticipant> get others =>
      activeParticipants.where((p) => !p.isMe).toList();

  List<MatchParticipant> get acceptedOthers =>
      acceptedParticipants.where((p) => !p.isMe).toList();

  List<MatchParticipant> get unratedOpponents =>
      acceptedOthers.where((p) => !ratedUserIds.contains(p.userId)).toList();

  MatchParticipant? get myParticipant =>
      participants.where((p) => p.isMe).firstOrNull;

  bool get hasMyVote => myParticipant?.hasReported ?? false;

  int get votedCount =>
      acceptedParticipants.where((p) => p.hasReported).length;

  bool get needsMyConfirmation =>
      isAwaitingConfirmation && myStatus == 'ACCEPTED' && (!hasMyVote || isDisputed);

  int get acceptedCount => acceptedParticipants.length;

  MatchParticipant? get creator =>
      participants.where((p) => p.isCreator).firstOrNull;

  bool get canStart => isCreator && isPending && acceptedCount >= minPlayers;

  bool get isOneVsOne => maxPlayers <= 2;

  String get title => '$gameName · $formatName';

  String get styleLabel => isCompetitive ? 'Competitive' : 'Casual';

  factory ActiveMatch.fromJson(Map<String, dynamic> json) {
    final game = json['game'] is Map
        ? Map<String, dynamic>.from(json['game'])
        : const <String, dynamic>{};
    final format = json['format'] is Map
        ? Map<String, dynamic>.from(json['format'])
        : const <String, dynamic>{};
    final rawParticipants = json['participants'];
    final rawRated = json['rated_user_ids'];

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
      finishedAt: _toDate(json['finished_at']),
      reportDeadlineAt: _toDate(json['report_deadline_at']),
      winnerId: json['winner_id'] == null ? null : _toInt(json['winner_id']),
      isDraw: json['is_draw'] == true,
      ratedUserIds: rawRated is List
          ? rawRated.map((e) => _toInt(e)).where((id) => id > 0).toList()
          : const [],
      participants: rawParticipants is List
          ? rawParticipants
              .whereType<Map>()
              .map((p) => MatchParticipant.fromJson(Map<String, dynamic>.from(p)))
              .toList()
          : const [],
      suggestedStore: SuggestedStore.fromJson(json['suggested_store']),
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
