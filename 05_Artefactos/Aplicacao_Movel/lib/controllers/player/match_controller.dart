import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/player/match_models.dart';
import '../../models/player/matchmaking_models.dart';
import '../../services/player/match_service.dart';
export '../../services/player/match_service.dart' show MatchQrCode;
import '../../services/shared/app_polling_manager.dart';

enum PlayerMatchRelation {
  none,
  inviteSent,
  inviteReceived,
  scheduled,
  playing,
  atTable,
}

class MatchController extends ChangeNotifier {
  static final MatchController instance = MatchController();

  static const String _pollKey = 'player_matches';

  List<ActiveMatch> _matches = [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  final Set<int> _busyMatchIds = {};

  List<ActiveMatch> get matches => _matches;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  bool isBusy(int matchId) => _busyMatchIds.contains(matchId);

  List<ActiveMatch> get awaitingConfirmationMatches =>
      _matches.where((m) => m.isAwaitingConfirmation).toList();

  List<ActiveMatch> get incomingInviteMatches =>
      _matches.where((m) => m.isIncomingInvite).toList();

  int get incomingInviteCount =>
      _matches.where((m) => m.isIncomingInvite || m.needsMyConfirmation).length;

  ActiveMatch? get inProgressMatch =>
      _matches.where((m) => m.isInProgress).firstOrNull;

  void startPolling() {
    AppPollingManager.instance.setAppCallback(_pollKey, refresh, autoStart: true);
    refresh();
  }

  void stopPolling() {
    AppPollingManager.instance.removeAppCallback(_pollKey);
  }

  Future<void> refresh() async {
    if (_isLoading) return;
    _isLoading = true;
    try {
      _matches = await MatchService.fetchActiveMatches();
      _hasLoaded = true;
      _openOnNewAction();
    } catch (_) {
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  static const String _expandedPrefKey = 'matchmaking_your_matches_expanded';

  bool _sectionExpanded = true;
  bool _expandedPrefLoaded = false;
  final Set<String> _seenActionKeys = {};

  bool get sectionExpanded => _sectionExpanded;

  Future<void> loadSectionPreference() async {
    if (_expandedPrefLoaded) return;
    _expandedPrefLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _sectionExpanded = prefs.getBool(_expandedPrefKey) ?? true;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setSectionExpanded(bool value) async {
    if (_sectionExpanded == value) return;
    _sectionExpanded = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_expandedPrefKey, value);
    } catch (_) {}
  }

  void toggleSection() => setSectionExpanded(!_sectionExpanded);

  void _openOnNewAction() {
    final keys = _matches
        .where((m) => m.isIncomingInvite || m.needsMyConfirmation)
        .map((m) => '${m.id}_${m.status}');
    final hasNew = keys.any((k) => !_seenActionKeys.contains(k));
    _seenActionKeys.addAll(keys);
    if (hasNew && !_sectionExpanded) {
      _sectionExpanded = true;
    }
  }

  bool get isPlayingNow => inProgressMatch != null;

  PlayerMatchRelation relationWith(int userId) {
    var best = PlayerMatchRelation.none;
    int rank(PlayerMatchRelation r) => const {
          PlayerMatchRelation.none: 0,
          PlayerMatchRelation.inviteSent: 1,
          PlayerMatchRelation.inviteReceived: 2,
          PlayerMatchRelation.scheduled: 3,
          PlayerMatchRelation.atTable: 4,
          PlayerMatchRelation.playing: 5,
        }[r]!;

    for (final m in _matches) {
      if (m.isAwaitingConfirmation) continue;
      final other = m.others.where((p) => p.userId == userId).firstOrNull;
      if (other == null) continue;

      final PlayerMatchRelation r;
      if (m.isInProgress) {
        r = m.isOneVsOne ? PlayerMatchRelation.playing : PlayerMatchRelation.atTable;
      } else if (m.isIncomingInvite) {
        r = PlayerMatchRelation.inviteReceived;
      } else if (!m.isOneVsOne) {
        r = PlayerMatchRelation.atTable;
      } else if (other.isInvited) {
        r = PlayerMatchRelation.inviteSent;
      } else {
        r = PlayerMatchRelation.scheduled;
      }
      if (rank(r) > rank(best)) best = r;
    }
    return best;
  }

  ActiveMatch? incomingInviteFrom(int userId) => _matches
      .where((m) => m.isIncomingInvite && m.creator?.userId == userId)
      .firstOrNull;

  String get sectionSummary {
    final playing = inProgressMatch;
    if (playing != null) {
      final names = playing.others.map((p) => p.name.split(' ').first).toList();
      return names.isEmpty ? 'Playing now' : 'Playing now with ${names.join(', ')}';
    }
    final pendingConfirm =
        _matches.where((m) => m.needsMyConfirmation).length;
    if (pendingConfirm > 0) {
      return '$pendingConfirm match${pendingConfirm == 1 ? '' : 'es'} awaiting winner confirmation';
    }
    final invites = _matches.where((m) => m.isIncomingInvite).length;
    final total = _matches.length;
    final base = '$total match${total == 1 ? '' : 'es'}';
    return invites == 0 ? base : '$base · $invites new invite${invites == 1 ? '' : 's'}';
  }

  Future<String?> _run(int matchId, Future<void> Function() action) async {
    if (_busyMatchIds.contains(matchId)) return null;
    _busyMatchIds.add(matchId);
    notifyListeners();
    try {
      await action();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      _busyMatchIds.remove(matchId);
      await refresh();
    }
  }

  Future<String?> accept(int matchId) =>
      _run(matchId, () => MatchService.accept(matchId));
  Future<String?> decline(int matchId) =>
      _run(matchId, () => MatchService.decline(matchId));
  Future<String?> start(int matchId) =>
      _run(matchId, () => MatchService.start(matchId));
  Future<String?> cancel(int matchId) =>
      _run(matchId, () => MatchService.cancel(matchId));

  Future<({String? error, ActiveMatch? match})> finish(int matchId) async {
    if (_busyMatchIds.contains(matchId)) return (error: null, match: null);
    _busyMatchIds.add(matchId);
    notifyListeners();
    try {
      final updated = await MatchService.finish(matchId);
      return (error: null, match: updated);
    } catch (e) {
      return (error: e.toString().replaceFirst('Exception: ', ''), match: null);
    } finally {
      _busyMatchIds.remove(matchId);
      await refresh();
    }
  }

  Future<({String? error, String? matchStatus, ActiveMatch? match})> reportResult(
    int matchId, {
    int? winnerId,
    bool isDraw = false,
  }) async {
    if (_busyMatchIds.contains(matchId)) {
      return (error: null, matchStatus: null, match: null);
    }
    _busyMatchIds.add(matchId);
    notifyListeners();
    try {
      final res = await MatchService.reportResult(
        matchId,
        winnerId: winnerId,
        isDraw: isDraw,
      );
      return (error: null, matchStatus: res.matchStatus, match: res.match);
    } catch (e) {
      return (
        error: e.toString().replaceFirst('Exception: ', ''),
        matchStatus: null,
        match: null,
      );
    } finally {
      _busyMatchIds.remove(matchId);
      await refresh();
    }
  }

  Future<String?> rateOpponents(
    int matchId,
    List<Map<String, dynamic>> ratings,
  ) =>
      _run(matchId, () => MatchService.rateOpponents(matchId, ratings));

  bool _isCreating = false;
  bool get isCreating => _isCreating;

  // ---------------------------------------------------------------------------
  // QR code e revanche (devolvem a mensagem de erro, ou null se correu bem)
  // ---------------------------------------------------------------------------

  Future<({MatchQrCode? qr, String? error})> createQrMatch({
    required int formatId,
    required String playStyle,
  }) async {
    try {
      final qr = await MatchService.createQrMatch(formatId: formatId, playStyle: playStyle);
      await refresh();
      return (qr: qr, error: null);
    } catch (e) {
      return (qr: null, error: e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<({MatchQrCode? qr, String? error})> refreshQrCode(int matchId) async {
    try {
      return (qr: await MatchService.refreshQrCode(matchId), error: null);
    } catch (e) {
      return (qr: null, error: e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<({bool started, String? error})> joinByQr(String scannedText) async {
    try {
      final result = await MatchService.joinByQr(scannedText);
      await refresh();
      return (started: result.started, error: null);
    } catch (e) {
      return (started: false, error: e.toString().replaceFirst('Exception: ', ''));
    }
  }

  /// Desistência: devolve null se correu bem, ou a mensagem de erro.
  Future<String?> abandon(int matchId) =>
      _run(matchId, () => MatchService.abandon(matchId));

  Future<String?> rematch(int matchId) async {
    try {
      await MatchService.rematch(matchId);
      await refresh();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  ActiveMatch? matchById(int matchId) =>
      _matches.where((m) => m.id == matchId).firstOrNull;

  Future<String?> createMatch({
    required int formatId,
    required List<int> invitedUserIds,
    required String origin,
    required String playStyle,
    required String startTime,
  }) async {
    if (_isCreating) return null;
    _isCreating = true;
    notifyListeners();
    try {
      await MatchService.createMatch(
        formatId: formatId,
        invitedUserIds: invitedUserIds,
        origin: origin,
        playStyle: playStyle,
        startTime: startTime,
      );
      clearTable();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isCreating = false;
      await refresh();
    }
  }

  final List<MatchmakingPlayer> _table = [];
  String _tableOrigin = 'CHALLENGE';

  List<MatchmakingPlayer> get tablePlayers => List.unmodifiable(_table);
  String get tableOrigin => _tableOrigin;
  bool isAtTable(int userId) => _table.any((p) => p.id == userId);

  bool toggleTablePlayer(
    MatchmakingPlayer player, {
    required int maxPlayers,
    required String origin,
  }) {
    if (isAtTable(player.id)) {
      _table.removeWhere((p) => p.id == player.id);
    } else {
      if (_table.length + 1 >= maxPlayers) return false;
      _table.add(player);
      _tableOrigin = origin;
    }
    notifyListeners();
    return true;
  }

  void clearTable() {
    if (_table.isEmpty) return;
    _table.clear();
    notifyListeners();
  }

  void reset() {
    stopPolling();
    _matches = [];
    _isLoading = false;
    _hasLoaded = false;
    _isCreating = false;
    _busyMatchIds.clear();
    _seenActionKeys.clear();
    _table.clear();
    notifyListeners();
  }
}
