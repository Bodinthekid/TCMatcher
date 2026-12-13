/// Bloco de estatísticas (geral, de um jogo ou de um formato).
/// Win rate = (vitórias + 0,5 × empates) / partidas.
class StatsLine {
  final int matches;
  final int wins;
  final int losses;
  final int draws;
  final int winRate;

  const StatsLine({
    this.matches = 0,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.winRate = 0,
  });

  /// Ex.: "3-1-1" (vitórias-derrotas-empates).
  String get record => '$wins-$losses-$draws';

  factory StatsLine.fromJson(Map<String, dynamic> json) => StatsLine(
        matches: _toInt(json['matches']),
        wins: _toInt(json['wins']),
        losses: _toInt(json['losses']),
        draws: _toInt(json['draws']),
        winRate: _toInt(json['win_rate']),
      );
}

class FormatStats {
  final int formatId;
  final String formatName;
  final StatsLine line;

  const FormatStats({
    required this.formatId,
    required this.formatName,
    required this.line,
  });

  factory FormatStats.fromJson(Map<String, dynamic> json) => FormatStats(
        formatId: _toInt(json['format_id']),
        formatName: (json['format_name'] ?? '').toString(),
        line: StatsLine.fromJson(json),
      );
}

class GameStats {
  final int gameId;
  final String gameName;
  final StatsLine line;
  final List<FormatStats> formats;

  const GameStats({
    required this.gameId,
    required this.gameName,
    required this.line,
    required this.formats,
  });

  factory GameStats.fromJson(Map<String, dynamic> json) {
    final raw = json['formats'];
    return GameStats(
      gameId: _toInt(json['game_id']),
      gameName: (json['game_name'] ?? '').toString(),
      line: StatsLine.fromJson(json),
      formats: raw is List
          ? raw
              .whereType<Map>()
              .map((f) => FormatStats.fromJson(Map<String, dynamic>.from(f)))
              .toList()
          : const [],
    );
  }
}

/// Estatísticas de sempre do jogador (só partidas confirmadas que contam).
class PlayerAllTimeStats {
  final StatsLine overall;
  final List<GameStats> byGame;

  const PlayerAllTimeStats({
    this.overall = const StatsLine(),
    this.byGame = const [],
  });

  bool get isEmpty => overall.matches == 0;

  factory PlayerAllTimeStats.fromJson(dynamic raw) {
    if (raw is! Map) return const PlayerAllTimeStats();
    final json = Map<String, dynamic>.from(raw);
    final overall = json['overall'];
    final games = json['by_game'];
    return PlayerAllTimeStats(
      overall: overall is Map
          ? StatsLine.fromJson(Map<String, dynamic>.from(overall))
          : const StatsLine(),
      byGame: games is List
          ? games
              .whereType<Map>()
              .map((g) => GameStats.fromJson(Map<String, dynamic>.from(g)))
              .toList()
          : const [],
    );
  }
}

int _toInt(dynamic raw) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse('$raw') ?? 0;
}
