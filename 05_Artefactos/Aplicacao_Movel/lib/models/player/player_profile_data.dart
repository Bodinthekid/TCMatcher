import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../utils/game_visuals.dart';
import '../shared/favorite_game_option.dart';
import 'player_stats_models.dart';

class MatchOpponentSummary {
  final int userId;
  final String name;
  final String? username;
  final String? avatarUrl;

  const MatchOpponentSummary({
    required this.userId,
    required this.name,
    this.username,
    this.avatarUrl,
  });

  factory MatchOpponentSummary.fromJson(Map<String, dynamic> json) {
    return MatchOpponentSummary(
      userId: _parseInt(json['user_id'] ?? json['id']),
      name: (json['name'] ?? 'Player').toString(),
      username: json['username']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
    );
  }
}

class PlayerMatchData {
  final int? matchId;
  final bool isWin;
  final bool isDraw;
  final String opponent;
  final String gameFormat;
  final String score;
  final String dateLabel;
  final List<MatchOpponentSummary> unratedOpponents;

  /// Quando a partida terminou (para permitir revanche nas 24 h seguintes).
  final DateTime? playedAt;

  const PlayerMatchData({
    this.matchId,
    this.playedAt,
    required this.isWin,
    this.isDraw = false,
    required this.opponent,
    required this.gameFormat,
    required this.score,
    required this.dateLabel,
    this.unratedOpponents = const [],
  });

  factory PlayerMatchData.fromApiJson(Map<String, dynamic> json) {
    final isWin = json['is_win'] == true;
    final isDraw = json['is_draw'] == true;
    final rawOpponents = json['opponents'] is List ? json['opponents'] as List : const [];
    final oppNames = rawOpponents
        .whereType<Map>()
        .map((o) => (o['name'] ?? 'Player').toString())
        .toList();
    final rawUnrated =
        json['unrated_opponents'] is List ? json['unrated_opponents'] as List : const [];
    final unrated = rawUnrated
        .whereType<Map>()
        .map((o) => MatchOpponentSummary.fromJson(Map<String, dynamic>.from(o)))
        .where((o) => o.userId > 0)
        .toList();

    final gameName = (json['game_name'] ?? 'TCG').toString();
    final formatName = (json['format_name'] ?? '').toString();
    final gameFormat = formatName.isEmpty ? gameName : '$gameName · $formatName';

    return PlayerMatchData(
      matchId: _parseInt(json['id']),
      isWin: isWin,
      isDraw: isDraw,
      opponent: oppNames.isEmpty ? 'Match' : 'vs. ${oppNames.join(', ')}',
      gameFormat: gameFormat,
      // "Forfeit" quando EU abandonei (desistência = derrota)
      score: json['abandoned'] == true
          ? 'Forfeit'
          : (isDraw ? 'Draw' : (isWin ? 'Win' : 'Loss')),
      dateLabel: _formatRelativeDate(json['played_at']?.toString()),
      unratedOpponents: unrated,
      playedAt: DateTime.tryParse('${json['played_at'] ?? ''}')?.toLocal(),
    );
  }

  /// Revanche disponível até 24 h depois do fim da partida.
  bool get canRematch =>
      matchId != null &&
      playedAt != null &&
      DateTime.now().difference(playedAt!) < const Duration(hours: 24);
}

class PlayerReviewData {
  final String reviewerKey;
  final int? reviewerId;
  final String? reviewerName;
  final String? reviewerUsername;
  final String? reviewerAvatarUrl;
  final int rating;
  final String review;
  final String? createdAtLabel;

  const PlayerReviewData({
    required this.reviewerKey,
    this.reviewerId,
    this.reviewerName,
    this.reviewerUsername,
    this.reviewerAvatarUrl,
    required this.rating,
    required this.review,
    this.createdAtLabel,
  });

  factory PlayerReviewData.fromApiJson(Map<String, dynamic> json) {
    final name = (json['reviewer_name'] ?? 'Player').toString();
    final rawUser = json['reviewer_username']?.toString().trim();
    final username = (rawUser == null || rawUser.isEmpty)
        ? name.toLowerCase().replaceAll(RegExp(r'\s+'), '')
        : rawUser.replaceFirst('@', '');

    return PlayerReviewData(
      reviewerKey: username,
      reviewerId: _parseInt(json['reviewer_id']),
      reviewerName: name,
      reviewerUsername: username,
      reviewerAvatarUrl: json['reviewer_avatar_url']?.toString(),
      rating: _parseInt(json['rating']).clamp(0, 5),
      review: (json['comment'] ?? '').toString(),
      createdAtLabel: _formatRelativeDate(json['created_at']?.toString()),
    );
  }
}

class PlayerTournamentData {
  final int? tournamentId;
  final String title;
  final String game;
  final String date;
  final String result;
  final int? placement;
  final Color color;

  const PlayerTournamentData({
    this.tournamentId,
    required this.title,
    required this.game,
    required this.date,
    required this.result,
    this.placement,
    required this.color,
  });

  factory PlayerTournamentData.fromApiJson(Map<String, dynamic> json) {
    final gameId = _parseInt(json['game_id'], fallback: 1);
    final visuals = GameVisuals.of(gameId);
    final rawDate = json['date']?.toString();

    return PlayerTournamentData(
      tournamentId: _parseInt(json['id']),
      title: (json['title'] ?? 'Tournament').toString(),
      game: (json['game_name'] ?? 'TCG').toString(),
      date: _formatShortDate(rawDate),
      result: (json['result'] ?? '-').toString(),
      placement: json['placement'] == null ? null : _parseInt(json['placement']),
      color: visuals.color,
    );
  }
}

class PlayerProfileData {
  final String key;
  final String name;
  final String username;
  final String avatarUrl;
  final String statusLabel;
  final Color statusColor;
  final String bio;
  final int followers;
  final int following;
  final Set<String> favoriteGameIds;
  final int weeklyMatches;
  final int winRate;
  final List<PlayerMatchData> matches;
  final double rating;
  final int ratingCount;
  final List<PlayerReviewData> reviews;
  final List<PlayerTournamentData> tournaments;

  /// Estatísticas de sempre (geral, por jogo e por formato).
  final PlayerAllTimeStats allTimeStats;

  /// Nº de partidas que o jogador abandonou (desistências).
  final int abandonedCount;

  const PlayerProfileData({
    required this.key,
    required this.name,
    required this.username,
    required this.avatarUrl,
    required this.statusLabel,
    required this.statusColor,
    required this.bio,
    required this.followers,
    required this.following,
    required this.favoriteGameIds,
    required this.weeklyMatches,
    required this.winRate,
    required this.matches,
    required this.rating,
    required this.ratingCount,
    required this.reviews,
    required this.tournaments,
    this.allTimeStats = const PlayerAllTimeStats(),
    this.abandonedCount = 0,
  });

  factory PlayerProfileData.empty({
    String name = 'Player',
    String username = 'player',
    String avatarUrl = '',
    String statusLabel = 'Offline',
    Color statusColor = AppColors.statusOffline,
    String bio = '',
  }) {
    return PlayerProfileData(
      key: username,
      name: name,
      username: username,
      avatarUrl: avatarUrl,
      statusLabel: statusLabel,
      statusColor: statusColor,
      bio: bio,
      followers: 0,
      following: 0,
      favoriteGameIds: const {},
      weeklyMatches: 0,
      winRate: 0,
      matches: const [],
      rating: 0.0,
      ratingCount: 0,
      reviews: const [],
      tournaments: const [],
    );
  }

  factory PlayerProfileData.fromApiJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? 'Player').toString();
    final rawUsername = json['username']?.toString().trim();
    final username = (rawUsername != null && rawUsername.isNotEmpty)
        ? rawUsername.replaceFirst('@', '')
        : name.toLowerCase().replaceAll(RegExp(r'\s+'), '');

    final statusId = _parseInt(json['presence_status_id'], fallback: 3);
    final statusLabel = (json['presence_status_name'] ??
            (statusId == 1
                ? 'Online'
                : statusId == 2
                    ? 'Available to Play'
                    : 'Offline'))
        .toString();
    final statusColor = switch (statusId) {
      1 => AppColors.statusOnline,
      2 => AppColors.statusAvailable,
      _ => AppColors.statusOffline,
    };

    final rawGames = json['favorite_games'];
    final favApiIds = rawGames is List
        ? rawGames
            .whereType<Map>()
            .map((g) => _parseInt(g['id']))
            .where((id) => id > 0)
        : const <int>[];

    final rawMatches = json['matches'] is List ? json['matches'] as List : const [];
    final rawReviews = json['reviews'] is List ? json['reviews'] as List : const [];
    final rawTournaments =
        json['tournaments'] is List ? json['tournaments'] as List : const [];

    return PlayerProfileData(
      key: '${json['id'] ?? username}',
      name: name,
      username: username,
      avatarUrl: (json['avatar_url'] ?? '').toString(),
      statusLabel: statusLabel,
      statusColor: statusColor,
      bio: (json['bio'] ?? '').toString(),
      followers: 0,
      following: 0,
      favoriteGameIds: favoriteGameOptionIds(favApiIds),
      weeklyMatches: _parseInt(json['weekly_matches']),
      winRate: _parseInt(json['weekly_win_rate']),
      allTimeStats: PlayerAllTimeStats.fromJson(json['stats']),
      abandonedCount: _parseInt(json['abandoned_count']),
      matches: rawMatches
          .whereType<Map>()
          .map((m) => PlayerMatchData.fromApiJson(Map<String, dynamic>.from(m)))
          .toList(),
      rating: (json['rating'] is num)
          ? (json['rating'] as num).toDouble()
          : double.tryParse('${json['rating'] ?? 0}') ?? 0.0,
      ratingCount: _parseInt(json['rating_count']),
      reviews: rawReviews
          .whereType<Map>()
          .map((r) => PlayerReviewData.fromApiJson(Map<String, dynamic>.from(r)))
          .toList(),
      tournaments: rawTournaments
          .whereType<Map>()
          .map((t) =>
              PlayerTournamentData.fromApiJson(Map<String, dynamic>.from(t)))
          .toList(),
    );
  }
}

int _parseInt(dynamic raw, {int fallback = 0}) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse('$raw') ?? fallback;
}

String _formatRelativeDate(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final dt = DateTime.tryParse(raw)?.toLocal();
  if (dt == null) return '';
  final diff = DateTime.now().difference(dt);
  if (diff.inDays == 0) return 'Today';
  if (diff.inDays == 1) return 'Yesterday';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}';
}

String _formatShortDate(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final dt = DateTime.tryParse(raw)?.toLocal();
  if (dt == null) return raw;
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[dt.month - 1]} ${dt.day}';
}
