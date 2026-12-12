import 'package:flutter/material.dart';
import '../../controllers/player/connection_controller.dart';
import '../../models/player/notification_item_model.dart';
import '../../services/player/notifications_service.dart';
import '../../services/shared/auth_services.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/notifications/notification_activity_tile.dart';
import '../../widgets/player/notifications/notification_request_tile.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _connectionController = ConnectionController();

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
    } catch (e) {
      debugPrint('[NOTIFICATIONS ERROR] $e');
      if (!mounted) return;
      setState(() => _isLoadingActivity = false);
    }
  }

  Future<void> _respond(int connectionId, {required bool accept}) async {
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
        listenable: _connectionController,
        builder: (_, _) => RefreshIndicator(
          onRefresh: _loadData,
          color: AppColors.accentCyan,
          backgroundColor: AppColors.surface,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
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
                    onAccept: () => _respond(req.connectionId, accept: true),
                    onDecline: () => _respond(req.connectionId, accept: false),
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
                ..._lastWeek.map((item) => NotificationActivityTile(item: item)),
              _sectionTitle('LAST 30 DAYS'),
              if (!_isLoadingActivity && _lastMonth.isEmpty)
                _emptyText('No activity in the last 30 days.')
              else
                ..._lastMonth.map((item) => NotificationActivityTile(item: item)),
            ],
          ),
        ),
      ),
    );
  }
}