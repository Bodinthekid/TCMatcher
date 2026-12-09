import 'package:flutter/material.dart';
import '../../controllers/player/connection_controller.dart';
import '../../models/player/connection_models.dart';
import '../../services/player/player_service.dart';
import '../../services/shared/auth_services.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/profile/connections_list_sheet.dart';
import '../../widgets/player/profile/profile_favorite_games.dart';
import '../../widgets/player/profile/profile_header_card.dart';
import '../../widgets/player/profile/profile_menu_drawer.dart';

/// Ecrã de perfil do jogador (próprio perfil ou visualização de outro jogador).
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
    this.avatarUrl = 'https://i.pravatar.cc/150?img=47',
    this.statusLabel = 'Available to Play',
    this.statusColor = AppColors.statusAvailable,
    this.bio =
        'Competitive Standard player & casual Commander enthusiast. Always down for local matches!',
    this.showBackButton = false,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Controlador dedicado ao estado e ações de conexões deste perfil.
  final ConnectionController _connectionController = ConnectionController();

  // Campos locais do perfil carregados do backend e preservados entre reconstruções.
  late String _displayName;
  late String _displayHandle;
  late String _displayAvatarUrl;
  late String _displayBio;

  // Verdadeiro quando o ecrã representa o perfil do utilizador autenticado.
  bool get _isOwnProfile => !widget.showBackButton;

  // Resolve o ID do utilizador cujo perfil está a ser exibido.
  int? get _targetUserId {
    if (_isOwnProfile) {
      return AuthService.currentUserId;
    }
    return widget.userId;
  }

  // Inicializa os valores exibidos a partir dos parâmetros recebidos.
  void _syncProfileFieldsFromWidget() {
    final resolvedName =
        widget.name ?? AuthService.currentUserName ?? 'Player';
    final cleanHandle = resolvedName.toLowerCase().replaceAll(' ', '');

    _displayName = resolvedName;
    _displayHandle = widget.handleAndLocation ?? '@$cleanHandle';
    _displayAvatarUrl = widget.avatarUrl;
    _displayBio = widget.bio;
  }

  @override
  void initState() {
    super.initState();
    _syncProfileFieldsFromWidget();
    // Escuta alterações do controlador de conexões para atualizar a UI.
    _connectionController.addListener(_onConnectionsChanged);
    _refreshAllProfileData();
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Atualiza os campos base apenas se o utilizador alvo ou modo do ecrã mudar.
    if (oldWidget.userId != widget.userId ||
        oldWidget.showBackButton != widget.showBackButton) {
      _syncProfileFieldsFromWidget();
      _refreshAllProfileData();
    }
  }

  @override
  void dispose() {
    _connectionController.removeListener(_onConnectionsChanged);
    _connectionController.dispose();
    super.dispose();
  }

  // Reconstrói apenas quando o estado de conexões muda.
  void _onConnectionsChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  // Busca os dados reais do perfil no backend para não voltar aos valores default.
  Future<void> _loadProfileDetails() async {
    final targetId = _targetUserId;
    if (targetId == null || targetId <= 0) return;

    try {
      final Map<String, dynamic>? profileMap = await _fetchProfileMapFromBackend(
        userId: targetId,
        isOwnProfile: _isOwnProfile,
      );

      if (profileMap == null || !mounted) return;

      final fetchedName = (profileMap['name'] as String?)?.trim();
      final fetchedUsername = (profileMap['username'] as String?)?.trim();
      final fetchedBio = profileMap['bio'] as String?;
      final fetchedAvatar = (profileMap['avatar_url'] as String?)?.trim();

      setState(() {
        if (fetchedName != null && fetchedName.isNotEmpty) {
          _displayName = fetchedName;
          if (_isOwnProfile) {
            AuthService.currentUserName = fetchedName;
          }
        }

        if (fetchedUsername != null && fetchedUsername.isNotEmpty) {
          _displayHandle =
              fetchedUsername.startsWith('@') ? fetchedUsername : '@$fetchedUsername';
        } else if (fetchedName != null && fetchedName.isNotEmpty) {
          _displayHandle = '@${fetchedName.toLowerCase().replaceAll(' ', '')}';
        }

        if (fetchedBio != null) {
          _displayBio = fetchedBio;
        }

        if (fetchedAvatar != null && fetchedAvatar.isNotEmpty) {
          _displayAvatarUrl = fetchedAvatar;
        }
      });
    } catch (_) {
      // Mantém os valores atuais em memória caso ocorra falha de rede ou método ausente.
    }
  }

  // Lê o perfil atual do backend quando é o próprio utilizador autenticado.
  Future<Map<String, dynamic>?> _fetchProfileMapFromBackend({
    required int userId,
    required bool isOwnProfile,
  }) async {
    if (!isOwnProfile) return null;
    try {
      return await PlayerService.getMyProfile();
    } catch (_) {
      return null;
    }
  }

  // Busca as conexões reais na API para o utilizador alvo (se houver ID válido).
  Future<void> _loadConnections() async {
    final targetId = _targetUserId;
    if (targetId == null || targetId <= 0) return;

    await _connectionController.loadConnectionsForUser(
      targetId,
      includePendingForCurrentUser: _isOwnProfile,
    );
  }

  // Recarrega tanto os dados do perfil como as conexões.
  Future<void> _refreshAllProfileData() async {
    await Future.wait([
      _loadProfileDetails(),
      _loadConnections(),
    ]);
  }

  // Chamado após editar o perfil para recarregar dados do backend e conexões.
  Future<void> _handleProfileUpdated() async {
    await _refreshAllProfileData();
  }

  // Abre a bottom sheet com as conexões e, no perfil próprio, pedidos pendentes.
  void _openConnectionsSheet(String displayName) {
    showConnectionsListSheet(
      context: context,
      title: _isOwnProfile ? 'My Connections' : '$displayName · Connections',
      connections: _connectionController.connections,
      pendingRequests: _connectionController.pendingRequests,
      controller: _connectionController,
      showPendingSection: _isOwnProfile,
    );
  }

  // Trata o clique no botão de conexão ao visualizar o perfil de outro jogador.
  Future<void> _handleConnectTap() async {
    final targetId = _targetUserId;
    if (targetId == null || targetId <= 0) return;

    final status = _connectionController.relationStatus;
    bool ok = false;

    if (status == ConnectionRelationStatus.none) {
      // Envia um novo pedido de conexão.
      ok = await _connectionController.sendRequest(targetId);
    } else if (status == ConnectionRelationStatus.pendingReceived) {
      // Aceita o pedido de conexão recebido pendente.
      final connId = _connectionController.relationConnectionId;
      if (connId != null) {
        ok = await _connectionController.respondToRequest(connId, accept: true);
      }
    } else {
      // Remove conexão existente (`accepted`) ou cancela pedido enviado (`pendingSent`).
      ok = await _connectionController.removeConnection(targetId);
    }

    if (!mounted) return;

    if (!ok && _connectionController.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_connectionController.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      // Drawer lateral disponível apenas no perfil próprio.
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
          onRefresh: _refreshAllProfileData,
          color: AppColors.accentCyan,
          backgroundColor: AppColors.surface,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Cabeçalho com estatística clicável de conexões e botão dinâmico.
                ProfileHeaderCard(
                  name: _displayName,
                  handleAndLocation: _displayHandle,
                  avatarUrl: _displayAvatarUrl,
                  statusLabel: widget.statusLabel,
                  statusColor: widget.statusColor,
                  bio: _displayBio,
                  connectionsCount: _connectionController.connectionsCount,
                  isEditable: _isOwnProfile,
                  onProfileUpdated: _handleProfileUpdated,
                  onConnectionsTap: () => _openConnectionsSheet(_displayName),
                  onConnect: _handleConnectTap,
                  onMessage: () {
                    // TODO: ligar abertura de DM com este jogador se necessário.
                  },
                  relationStatus: _connectionController.relationStatus,
                  isConnectionSubmitting: _connectionController.isSubmitting,
                ),
                const SizedBox(height: 22),
                // Jogos favoritos do jogador.
                ProfileFavoriteGames(
                  isEditable: _isOwnProfile,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}