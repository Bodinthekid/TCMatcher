import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

/// Formato de um jogo (ex.: Magic · Commander, 2 a 6 jogadores).
class GameFormat {
  final int id;
  final int gameId;
  final String gameName;
  final String code;
  final String name;
  final int minPlayers;
  final int maxPlayers;

  const GameFormat({
    required this.id,
    required this.gameId,
    required this.gameName,
    required this.code,
    required this.name,
    required this.minPlayers,
    required this.maxPlayers,
  });

  bool get isMultiplayer => maxPlayers > 2;

  String get playersLabel =>
      isMultiplayer ? '$minPlayers–$maxPlayers players' : '1 vs 1';

  factory GameFormat.fromJson(Map<String, dynamic> json) {
    return GameFormat(
      id: _toInt(json['id']),
      gameId: _toInt(json['game_id']),
      gameName: (json['game_name'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      minPlayers: _toInt(json['min_players'], fallback: 2),
      maxPlayers: _toInt(json['max_players'], fallback: 2),
    );
  }
}

/// Jogo de TCG disponível no matchmaking (derivado dos formatos).
class MatchmakingGame {
  final int id;
  final String name;

  const MatchmakingGame({required this.id, required this.name});
}

/// Jogador devolvido pela lista de candidatos ou pela busca.
class MatchmakingPlayer {
  final int id;
  final String name;
  final String? username;
  final String? avatarUrl;
  final int presenceStatusId;
  final String presenceLabel;
  final String playStyle;
  final List<MatchmakingGame> games;
  final bool isConnection;
  final bool inMatch;

  /// Nº de partidas que abandonou (desistências).
  final int abandonedCount;

  /// Distância arredondada (só existe na lista de candidatos).
  final int? distanceMeters;

  /// Compatibilidade 1–99 (só existe na lista de candidatos).
  final int? fit;

  const MatchmakingPlayer({
    required this.id,
    required this.name,
    required this.username,
    required this.avatarUrl,
    required this.presenceStatusId,
    required this.presenceLabel,
    required this.playStyle,
    required this.games,
    required this.isConnection,
    required this.inMatch,
    this.abandonedCount = 0,
    this.distanceMeters,
    this.fit,
  });

  String get handle =>
      (username == null || username!.isEmpty) ? '' : '@$username';

  Color get statusColor {
    if (inMatch) return AppColors.accentCyan;
    switch (presenceStatusId) {
      case 1:
        return AppColors.statusOnline;
      case 2:
        return AppColors.statusAvailable;
      default:
        return AppColors.statusOffline;
    }
  }

  String get statusLabel => inMatch ? 'In a match' : presenceLabel;

  String? get distanceLabel {
    final d = distanceMeters;
    if (d == null) return null;
    if (d < 1000) return '~$d m';
    return '~${(d / 1000).toStringAsFixed(1)} km';
  }

  String get playStyleLabel =>
      playStyle == 'competitive' ? 'Competitive' : 'Casual';

  factory MatchmakingPlayer.fromJson(Map<String, dynamic> json) {
    final rawGames = json['games'];
    final games = rawGames is List
        ? rawGames
            .whereType<Map>()
            .map((g) => MatchmakingGame(
                  id: _toInt(g['id']),
                  name: (g['name'] ?? '').toString(),
                ))
            .toList()
        : <MatchmakingGame>[];

    final rawUsername = json['username']?.toString().trim();

    return MatchmakingPlayer(
      id: _toInt(json['id']),
      name: (json['name'] ?? 'Player').toString(),
      username: (rawUsername == null || rawUsername.isEmpty) ? null : rawUsername,
      avatarUrl: json['avatar_url']?.toString(),
      presenceStatusId: _toInt(json['presence_status_id'], fallback: 2),
      presenceLabel: (json['presence_status_name'] ?? 'Available to Play').toString(),
      playStyle: (json['play_style'] ?? 'casual').toString(),
      games: games,
      isConnection: json['is_connection'] == true,
      inMatch: json['in_match'] == true,
      abandonedCount: _toInt(json['abandoned_count']),
      distanceMeters: json['distance_m'] == null ? null : _toInt(json['distance_m']),
      fit: json['fit'] == null ? null : _toInt(json['fit']),
    );
  }
}

/// Erro devolvido quando o jogador não está a partilhar a localização.
class MatchmakingLocationRequired implements Exception {
  final String message;
  const MatchmakingLocationRequired(this.message);

  @override
  String toString() => message;
}

int _toInt(dynamic raw, {int fallback = 0}) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse('$raw') ?? fallback;
}
