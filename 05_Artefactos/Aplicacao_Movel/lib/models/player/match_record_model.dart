// Modelo de uma partida no histórico do perfil (adversários, resultado, data e
// estado de validação).
import 'player_profile_data.dart';

enum MatchValidationStatus { pending, validated, disputed }

class MatchRecordModel {
  final String id;
  final String gameFormat;
  final String score;
  final DateTime playedAt;
  final List<String> participants;
  final Map<String, String> votes;
  final MatchValidationStatus status;
  final String? confirmedWinner;

  const MatchRecordModel({
    required this.id,
    required this.gameFormat,
    required this.score,
    required this.playedAt,
    required this.participants,
    this.votes = const {},
    this.status = MatchValidationStatus.pending,
    this.confirmedWinner,
  });

  bool get isAllVoted => participants.every((p) => votes.containsKey(p));

  bool get hasDisagreement => votes.values.toSet().length > 1;

  MatchRecordModel copyWith({
    Map<String, String>? votes,
    MatchValidationStatus? status,
    String? confirmedWinner,
  }) {
    return MatchRecordModel(
      id: id,
      gameFormat: gameFormat,
      score: score,
      playedAt: playedAt,
      participants: participants,
      votes: votes ?? this.votes,
      status: status ?? this.status,
      confirmedWinner: confirmedWinner ?? this.confirmedWinner,
    );
  }

  PlayerMatchData toPlayerMatchData(String currentPlayer) {
    final opponents = participants.where((p) => p != currentPlayer).join(', ');
    final diff = DateTime.now().difference(playedAt).inDays;
    final dateLabel = diff == 0 ? 'Today' : (diff == 1 ? 'Yesterday' : '${diff}d ago');
    return PlayerMatchData(
      isWin: confirmedWinner == currentPlayer,
      opponent: 'vs. ${opponents.isEmpty ? 'Opponent' : opponents}',
      gameFormat: gameFormat,
      score: score,
      dateLabel: dateLabel,
    );
  }
}