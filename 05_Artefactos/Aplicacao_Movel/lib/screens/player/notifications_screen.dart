// Ecrã de notificações: pedidos de conexão pendentes e atividade recente
// (partidas, torneios, comunidades). Marca tudo como lido ao abrir.
import 'package:flutter/material.dart';
import '../../controllers/player/connection_controller.dart';
import '../../controllers/player/match_controller.dart';
import '../../models/player/match_models.dart';
import '../../models/player/notification_item_model.dart';
import '../../models/player/player_profile_data.dart';
import '../../services/player/match_service.dart';
import '../../services/player/notifications_service.dart';
import '../../services/shared/auth_services.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/matchmaking/confirm_match_result_sheet.dart';
import '../../widgets/player/matchmaking/rate_opponents_sheet.dart';
import '../../widgets/player/notifications/notification_activity_tile.dart';
import '../../widgets/player/notifications/notification_request_tile.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _connectionController = ConnectionController();
  final _matchController = MatchController.instance;

  List<NotificationItemModel> _lastWeek = [];
  List<NotificationItemModel> _lastMonth = [];
  bool _isLoadingActivity = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _connectionController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final userId = AuthService.currentUserId;
    await Future.wait([
      if (userId != null && userId > 0)
        _connectionController.loadConnectionsForUser(
          userId,
          includePendingForCurrentUser: true,
        ),
      _matchController.refresh(),
      _loadNotifications(),
    ]);
  }

  Future<void> _loadNotifications() async {
    try {
      final result = await NotificationsService.fetchMyNotifications();
      if (!mounted) return;
      setState(() {
        _lastWeek = result.lastWeek;
        _lastMonth = result.lastMonth;
        _isLoadingActivity = false;
      });
      if (result.unreadCount > 0) {
        NotificationsService.markAllRead();
      }
    } catch (e) {
      debugPrint('[NOTIFICATIONS ERROR] $e');
      if (!mounted) return;
      setState(() => _isLoadingActivity = false);
    }
  }

  Future<void> _respondConnection(int connectionId, {required bool accept}) async {
    final ok = await _connectionController.respondToRequest(
      connectionId,
      accept: accept,
    );
    if (!mounted) return;
    final msg = ok
        ? (accept ? 'Connection accepted!' : 'Request declined.')
        : (_connectionController.errorMessage ?? 'Action failed.');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _respondMatchInvite(int matchId, {required bool accept}) async {
    final err = accept
        ? await _matchController.accept(matchId)
        : await _matchController.decline(matchId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err ?? (accept ? 'Match invite accepted!' : 'Match invite declined.'),
        ),
      ),
    );
    await _loadNotifications();
  }

  Future<void> _handleNotificationTap(NotificationItemModel item) async {
    final refId = item.referenceId;
    if (refId == null) return;

    if (item.actionType == 'CONFIRM_MATCH' || item.actionType == 'RATE_MATCH') {
      try {
        final match = await MatchService.fetchMatchById(refId);
        if (!mounted || match == null) return;

        if (match.isAwaitingConfirmation) {
          final updated = await showConfirmMatchResultSheet(
            context: context,
            match: match,
          );
          if (updated == true && mounted) await _loadData();
        } else if (match.isConfirmed) {
          final opponents = match.unratedOpponents
              .map(
                (p) => MatchOpponentSummary(
                  userId: p.userId,
                  name: p.name,
                  username: p.username,
                  avatarUrl: p.avatarUrl,
                ),
              )
              .toList();
          if (opponents.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('You already rated all opponents for this match.')),
            );
            return;
          }
          final rated = await showRateOpponentsSheet(
            context: context,
            matchId: match.id,
            matchTitle: match.title,
            opponents: opponents,
          );
          if (rated == true && mounted) await _loadData();
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 10),
        child: Text(
          title,
          style: const TextStyle(
            color: AppColors.accentCyan,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
          ),
        ),
      );

  Widget _emptyText(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          text,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
      );

  Widget _matchActionTile(ActiveMatch match) {
    final isConfirm = match.isAwaitingConfirmation;
    final busy = _matchController.isBusy(match.id);
    final creatorName = match.creator?.name ?? 'Player';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: match.isDisputed ? AppColors.errorRed : AppColors.accentCyan,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (isConfirm ? AppColors.pokemonGold : AppColors.winGreen)
                  .withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isConfirm ? Icons.emoji_events_outlined : Icons.bolt_rounded,
              color: isConfirm ? AppColors.pokemonGold : AppColors.winGreen,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isConfirm
                      ? (match.isDisputed
                          ? 'Disputed match result'
                          : 'Confirm match winner')
                      : 'Match invite from $creatorName',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isConfirm
                      ? '${match.title} · ${match.votedCount}/${match.acceptedCount} confirmed'
                      : '${match.title} · ${match.styleLabel}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isConfirm)
            ElevatedButton(
              onPressed: busy
                  ? null
                  : () async {
                      final done = await showConfirmMatchResultSheet(
                        context: context,
                        match: match,
                      );
                      if (done == true && mounted) await _loadData();
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryPurple,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 34),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Confirm', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            )
          else ...[
            ElevatedButton(
              onPressed: busy ? null : () => _respondMatchInvite(match.id, accept: true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryPurple,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 32),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Accept', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed: busy ? null : () => _respondMatchInvite(match.id, accept: false),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary, size: 18),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Notifications',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([_connectionController, _matchController]),
        builder: (_, _) {
          final matchActions = [
            ..._matchController.awaitingConfirmationMatches,
            ..._matchController.incomingInviteMatches,
          ];

          return RefreshIndicator(
            onRefresh: _loadData,
            color: AppColors.accentCyan,
            backgroundColor: AppColors.surface,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                if (matchActions.isNotEmpty) ...[
                  _sectionTitle('MATCH ACTIONS'),
                  ...matchActions.map(_matchActionTile),
                ],
                _sectionTitle('CONNECTION REQUESTS'),
                if (_connectionController.isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.accentCyan),
                    ),
                  )
                else if (_connectionController.pendingRequests.isEmpty)
                  _emptyText('No pending connection requests.')
                else
                  ..._connectionController.pendingRequests.map(
                    (req) => NotificationRequestTile(
                      request: req,
                      isSubmitting: _connectionController.isSubmitting,
                      onAccept: () => _respondConnection(req.connectionId, accept: true),
                      onDecline: () => _respondConnection(req.connectionId, accept: false),
                    ),
                  ),
                _sectionTitle('LAST 7 DAYS'),
                if (_isLoadingActivity)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.accentCyan),
                    ),
                  )
                else if (_lastWeek.isEmpty)
                  _emptyText('No activity in the last 7 days.')
                else
                  ..._lastWeek.map(
                    (item) => NotificationActivityTile(
                      item: item,
                      onTap: item.isActionable
                          ? () => _handleNotificationTap(item)
                          : null,
                    ),
                  ),
                _sectionTitle('LAST 30 DAYS'),
                if (!_isLoadingActivity && _lastMonth.isEmpty)
                  _emptyText('No activity in the last 30 days.')
                else
                  ..._lastMonth.map(
                    (item) => NotificationActivityTile(
                      item: item,
                      onTap: item.isActionable
                          ? () => _handleNotificationTap(item)
                          : null,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
