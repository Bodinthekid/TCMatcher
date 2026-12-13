// Organiza o histórico de partidas do perfil (filtros e agrupamento das partidas
// confirmadas/validadas) para os separadores do perfil do jogador.
import 'package:flutter/material.dart';
import '../../models/player/match_record_model.dart';
import '../../models/player/player_profile_data.dart';

class MatchHistoryController extends ChangeNotifier {
  static final MatchHistoryController instance = MatchHistoryController();

  final List<MatchRecordModel> _matches = [
    MatchRecordModel(
      id: 'm_pending_1',
      gameFormat: 'Magic · Commander',
      score: '2–1',
      playedAt: DateTime.now(),
      participants: ['You', 'Eli R.'],
      votes: {'Eli R.': 'You'},
      status: MatchValidationStatus.pending,
    ),
  ];

  List<MatchRecordModel> pendingFor(String player) => _matches
      .where((m) =>
          m.participants.contains(player) &&
          m.status != MatchValidationStatus.validated)
      .toList();

  List<MatchRecordModel> validatedFor(String player) => _matches
      .where((m) =>
          m.participants.contains(player) &&
          m.status == MatchValidationStatus.validated)
      .toList();

  int weeklyMatchesFor(String player) {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return validatedFor(player).where((m) => m.playedAt.isAfter(cutoff)).length;
  }

  int winRateFor(String player) {
    final list = validatedFor(player);
    if (list.isEmpty) return 0;
    final wins = list.where((m) => m.confirmedWinner == player).length;
    return ((wins / list.length) * 100).round();
  }

  List<PlayerMatchData> historyFor(String player) =>
      validatedFor(player).map((m) => m.toPlayerMatchData(player)).toList();

  void createMatch({
    required String gameFormat,
    required String score,
    required List<String> participants,
  }) {
    _matches.insert(
      0,
      MatchRecordModel(
        id: 'm_${DateTime.now().millisecondsSinceEpoch}',
        gameFormat: gameFormat,
        score: score,
        playedAt: DateTime.now(),
        participants: participants,
      ),
    );
    notifyListeners();
  }

  void submitVote({
    required String matchId,
    required String voter,
    required String votedWinner,
  }) {
    final idx = _matches.indexWhere((m) => m.id == matchId);
    if (idx == -1) return;

    final current = _matches[idx];
    final nextVotes = {...current.votes, voter: votedWinner};
    final uniqueVotes = nextVotes.values.toSet();
    final allVoted = current.participants.every((p) => nextVotes.containsKey(p));

    MatchValidationStatus nextStatus = MatchValidationStatus.pending;
    String? winner;

    if (uniqueVotes.length > 1) {
      nextStatus = MatchValidationStatus.disputed;
    } else if (allVoted && uniqueVotes.length == 1) {
      nextStatus = MatchValidationStatus.validated;
      winner = uniqueVotes.first;
    }

    _matches[idx] = current.copyWith(
      votes: nextVotes,
      status: nextStatus,
      confirmedWinner: winner,
    );
    notifyListeners();
  }
}