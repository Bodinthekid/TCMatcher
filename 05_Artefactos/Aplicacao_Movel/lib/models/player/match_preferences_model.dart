enum PlayStyleOption {
  casual('Casual', 'Relaxed games, testing decks, and fun', 'casual'),
  competitive('Competitive', 'Tournament rules, meta decks, serious play', 'competitive'),
  any('Any Style', 'Open to both casual and competitive matches', 'any');

  final String label;
  final String description;

  /// Valor enviado à API (`play_style`).
  final String apiValue;
  const PlayStyleOption(this.label, this.description, this.apiValue);
}

enum StartTimeOption {
  now('Now'),
  in30Min('In 30 min'),
  tonight('Tonight'),
  thisWeekend('This weekend');

  final String label;
  const StartTimeOption(this.label);
}

class MatchPreferencesModel {
  final int distanceKm;
  final StartTimeOption startTime;
  final PlayStyleOption playStyle;

  /// Jogo selecionado (id de `tcg_games`). 1 = Magic: The Gathering.
  final int gameId;

  /// Formato selecionado (id de `game_formats`), ou null = qualquer formato.
  final int? formatId;

  const MatchPreferencesModel({
    this.distanceKm = 5,
    this.startTime = StartTimeOption.now,
    this.playStyle = PlayStyleOption.casual,
    this.gameId = 1,
    this.formatId,
  });

  String get formattedDistance => 'Within $distanceKm Km';

  MatchPreferencesModel copyWith({
    int? distanceMiles,
    StartTimeOption? startTime,
    PlayStyleOption? playStyle,
    int? gameId,
    int? formatId,
    bool clearFormat = false,
  }) {
    return MatchPreferencesModel(
      distanceKm: distanceMiles ?? distanceKm,
      startTime: startTime ?? this.startTime,
      playStyle: playStyle ?? this.playStyle,
      gameId: gameId ?? this.gameId,
      formatId: clearFormat ? null : (formatId ?? this.formatId),
    );
  }
}
