// Ecrã de perfil do jogador (o próprio ou de outro jogador): estatísticas, partidas,
// avaliações, torneios, conexões e botão de mensagem direta.
import 'package:flutter/material.dart';
import '../../controllers/player/connection_controller.dart';
import '../../controllers/player/match_controller.dart';
import '../../controllers/player/player_presence_controller.dart';
import '../../models/player/connection_models.dart';
import '../../models/player/player_profile_data.dart';
import '../../services/player/dm_thread_service.dart';
import '../../services/player/player_service.dart';
import '../../services/shared/auth_services.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/profile/connections_list_sheet.dart';
import '../../widgets/player/profile/profile_content_tabs.dart';
import '../../widgets/player/profile/profile_favorite_games.dart';
import '../../widgets/player/profile/profile_header_card.dart';
import '../../widgets/player/profile/profile_menu_drawer.dart';
import 'direct_message_screen.dart';

class ProfileScreen extends StatefulWidget {
  final int? userId;
  final String? name;
  final String? handleAndLocation;
  final String avatarUrl;
  final String statusLabel;
  final Color statusColor;
  final String bio;
  final bool showBackButton;

  const ProfileScreen({
    super.key,
    this.userId,
    this.name,
    this.handleAndLocation,
    this.avatarUrl = '',
    this.statusLabel = 'Available to Play',
    this.statusColor = AppColors.statusAvailable,
    this.bio = '',
    this.showBackButton = false,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _connectionController = ConnectionController();

  late String _displayName;
  late String _displayHandle;
  late String _displayAvatarUrl;
  late String _displayBio;
  late String _displayStatusLabel;
  late Color _displayStatusColor;
  PlayerProfileData? _remoteProfileData;

  bool get _isOwnProfile => !widget.showBackButton;
  int? get _targetUserId =>
      _isOwnProfile ? AuthService.currentUserId : widget.userId;

  void _syncFromWidget() {
    final resolvedName = widget.name ?? AuthService.currentUserName ?? 'Player';
    _displayName = resolvedName;
    _displayHandle = widget.handleAndLocation ??
        '@${resolvedName.toLowerCase().replaceAll(' ', '')}';
    _displayAvatarUrl = widget.avatarUrl;
    _displayBio = widget.bio;
    _displayStatusLabel = widget.statusLabel;
    _displayStatusColor = widget.statusColor;
  }

  @override
  void initState() {
    super.initState();
    _syncFromWidget();
    _connectionController.addListener(_onConnectionsChanged);
    // O Perfil fica vivo na barra de baixo: recarrega quando uma conexão
    // muda noutro ecrã (notificações, matchmaking, perfil de outro jogador)
    ConnectionController.changes.addListener(_onConnectionsChangedElsewhere);
    _refreshAll();
  }

  void _onConnectionsChangedElsewhere() {
    final targetId = _targetUserId;
    if (!mounted || targetId == null || targetId <= 0) return;
    _connectionController.loadConnectionsForUser(
      targetId,
      includePendingForCurrentUser: _isOwnProfile,
    );
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId ||
        oldWidget.showBackButton != widget.showBackButton) {
      _syncFromWidget();
      _refreshAll();
    }
  }

  @override
  void dispose() {
    ConnectionController.changes.removeListener(_onConnectionsChangedElsewhere);
    _connectionController.removeListener(_onConnectionsChanged);
    _connectionController.dispose();
    super.dispose();
  }

  void _onConnectionsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadProfileDetails() async {
    final targetId = _targetUserId;
    if (!_isOwnProfile && (targetId == null || targetId <= 0)) return;

    try {
      final profile = _isOwnProfile
          ? await PlayerService.getMyProfile()
          : await PlayerService.getPlayerProfile(targetId!);

      if (_isOwnProfile) {
        PlayerPresenceController.instance.syncFromProfileMap(profile);
      }

      if (!mounted) return;
      final parsed = PlayerProfileData.fromApiJson(profile);

      if (_isOwnProfile) {
        ProfileFavoriteGames.selectedGameIds.value = {...parsed.favoriteGameIds};
        if (parsed.name.isNotEmpty) {
          AuthService.currentUserName = parsed.name;
        }
      }

      setState(() {
        _remoteProfileData = parsed;
        if (parsed.name.isNotEmpty) _displayName = parsed.name;
        if (parsed.username.isNotEmpty) _displayHandle = '@${parsed.username}';
        _displayBio = parsed.bio;
        if (parsed.avatarUrl.trim().isNotEmpty) {
          _displayAvatarUrl = parsed.avatarUrl.trim();
        }
        if (!_isOwnProfile) {
          _displayStatusLabel = parsed.statusLabel;
          _displayStatusColor = parsed.statusColor;
        }
      });
    } catch (_) {}
  }

  Future<void> _refreshAll() async {
    final targetId = _targetUserId;
    await Future.wait([
      _loadProfileDetails(),
      if (_isOwnProfile) MatchController.instance.refresh(),
      if (targetId != null && targetId > 0)
        _connectionController.loadConnectionsForUser(
          targetId,
          includePendingForCurrentUser: _isOwnProfile,
        ),
    ]);
  }

  void _showSnack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _handleConnectTap() async {
    if (_connectionController.isSubmitting) return; // ignora toques repetidos
    final targetId = _targetUserId;
    if (targetId == null || targetId <= 0) {
      _connectionController.toggleLocalRequest();
      if (!mounted) return;
      final sent = _connectionController.relationStatus ==
          ConnectionRelationStatus.pendingSent;
      _showSnack(sent ? 'Connection request sent!' : 'Request cancelled.');
      return;
    }

    final status = _connectionController.relationStatus;
    bool ok = false;
    if (status == ConnectionRelationStatus.none) {
      ok = await _connectionController.sendRequest(targetId);
    } else if (status == ConnectionRelationStatus.pendingReceived) {
      final connId = _connectionController.relationConnectionId;
      if (connId != null) {
        ok = await _connectionController.respondToRequest(
          connId,
          accept: true,
          reloadUserId: targetId,
        );
      }
    } else {
      ok = await _connectionController.removeConnection(targetId);
    }

    if (!mounted) return;
    if (!ok && _connectionController.errorMessage != null) {
      _showSnack(_connectionController.errorMessage!);
    } else if (ok && status == ConnectionRelationStatus.none) {
      _showSnack('Connection request sent!');
    }
  }

  void _openDirectMessage() {
    final thread = DmThreadService.findOrCreate(
      playerName: _displayName,
      handle: _displayHandle,
      avatarUrl: _displayAvatarUrl,
      statusLabel: _displayStatusLabel,
      statusColor: _displayStatusColor,
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DirectMessageScreen(
          thread: thread,
          otherUserId: _targetUserId,
        ),
      ),
    );
  }

  void _handleConnectionsTap() {
    showConnectionsListSheet(
      context: context,
      title: _isOwnProfile ? 'My Connections' : '$_displayName · Connections',
      connections: _connectionController.connections,
      pendingRequests: _connectionController.pendingRequests,
      controller: _connectionController,
      showPendingSection: _isOwnProfile,
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileData = _remoteProfileData ??
        PlayerProfileData.empty(
          name: _displayName,
          username: _displayHandle.replaceFirst('@', ''),
          avatarUrl: _displayAvatarUrl,
          statusLabel: _displayStatusLabel,
          statusColor: _displayStatusColor,
          bio: _displayBio,
        );

    return Scaffold(
      backgroundColor: AppColors.background,
      endDrawer: _isOwnProfile ? const ProfileMenuDrawer() : null,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        automaticallyImplyLeading: widget.showBackButton,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_isOwnProfile)
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(
                  Icons.menu_rounded,
                  color: Colors.white,
                  size: 28,
                ),
                onPressed: () => Scaffold.of(ctx).openEndDrawer(),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshAll,
          color: AppColors.accentCyan,
          backgroundColor: AppColors.surface,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProfileHeaderCard(
                  name: _displayName,
                  handleAndLocation: _displayHandle,
                  avatarUrl: _displayAvatarUrl,
                  statusLabel: _displayStatusLabel,
                  statusColor: _displayStatusColor,
                  bio: _displayBio,
                  connectionsCount: _connectionController.connectionsCount,
                  isEditable: _isOwnProfile,
                  onProfileUpdated: _refreshAll,
                  onConnectionsTap: _handleConnectionsTap,
                  onConnect: _handleConnectTap,
                  onMessage: _openDirectMessage,
                  relationStatus: _connectionController.relationStatus,
                  isConnectionSubmitting: _connectionController.isSubmitting,
                ),
                const SizedBox(height: 22),
                ProfileFavoriteGames(
                  isEditable: _isOwnProfile,
                  gameIds: _isOwnProfile ? null : profileData.favoriteGameIds,
                ),
                const SizedBox(height: 18),
                ProfileContentTabs(
                  profileData: profileData,
                  isOwnProfile: _isOwnProfile,
                  onDataChanged: _refreshAll,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
