import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../controllers/player/discover_controller.dart';
import '../../models/player/nearby_player_model.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/discover/discover_map_preview.dart';
import '../../widgets/player/discover/discover_nearby_players_sheet.dart';
import '../../widgets/player/discover/discover_top_panel.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final DiscoverController _controller = DiscoverController();
  final GlobalKey<DiscoverMapPreviewState> _mapKey = GlobalKey<DiscoverMapPreviewState>();
  bool _isCentering = false;

  Future<void> _recenterMap() async {
    if (_isCentering) return;
    setState(() => _isCentering = true);
    final ok = await _mapKey.currentState?.recenter() ?? false;
    if (!mounted) return;
    setState(() => _isCentering = false);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not get your location. Check the location permission.')),
      );
    }
  }

  /// Botão pequeno e semitransparente para voltar a centrar o mapa em mim.
  Widget _recenterButton() {
    return Tooltip(
      message: 'Center on my location',
      child: Material(
        color: AppColors.surface.withValues(alpha: 0.82),
        shape: const CircleBorder(side: BorderSide(color: AppColors.cardBorder)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _recenterMap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Center(
              child: _isCentering
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.accentCyan,
                      ),
                    )
                  : const Icon(
                      Icons.my_location_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _controller.jumpToCollapsed();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
  }

  void _openPlayerProfile(NearbyPlayerModel player) {
    if (player.userId <= 0) return;

    final fallbackAvatar =
        'https://ui-avatars.com/api/?name=${Uri.encodeComponent(player.name)}';
    final resolvedAvatar =
        (player.avatarUrl != null && player.avatarUrl!.trim().isNotEmpty)
            ? player.avatarUrl!.trim()
            : fallbackAvatar;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          userId: player.userId,
          name: player.name,
          avatarUrl: resolvedAvatar,
          statusLabel: player.isReady ? 'Available to Play' : 'Nearby',
          statusColor: player.isReady
              ? AppColors.statusAvailable
              : AppColors.textSecondary,
          showBackButton: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final mq = MediaQuery.of(context);

    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) {
        final isKeyboardVisible =
            mq.viewInsets.bottom > 0 || _controller.searchFocusNode.hasFocus;
        final activePlayers = _controller.isDiscoverable
            ? _controller.nearbyPlayers
            : const <NearbyPlayerModel>[];

        return Scaffold(
          backgroundColor: AppColors.background,
          resizeToAvoidBottomInset: false,
          body: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: DiscoverMapPreview(
                  key: _mapKey,
                  nearbyPlayers: activePlayers,
                  onPlayerSelected: _openPlayerProfile,
                ),
              ),
              DiscoverTopPanel(
                searchFocusNode: _controller.searchFocusNode,
                isTopExpanded: _controller.isTopExpanded,
                selectedGameFilters: _controller.selectedGameFilters,
                availableToPlay: _controller.availableToPlay,
                onToggleTopPanel: _controller.toggleTopPanel,
                onNotificationsTap: _openNotifications,
                onFilterSelected: _controller.toggleGameFilter,
                onAvailableToPlayChanged: _controller.setAvailableToPlay,
              ),
              // Botão de centrar: fica sempre logo acima da lista "Nearby Players"
              if (!isKeyboardVisible)
                Positioned.fill(
                  // Camada só com o botão: os toques fora dele passam para o mapa
                  child: LayoutBuilder(
                    builder: (context, constraints) => Stack(
                      children: [
                        AnimatedBuilder(
                          animation: _controller.sheetController,
                          builder: (context, child) {
                            final sheetSize = _controller.sheetController.isAttached
                                ? _controller.sheetController.size
                                : _controller.lastSheetSize;
                            return Positioned(
                              right: 14,
                              bottom: sheetSize * constraints.maxHeight + 12,
                              child: child!,
                            );
                          },
                          // PointerInterceptor: no Chrome o botão por cima do mapa recebe o toque
                          child: PointerInterceptor(child: _recenterButton()),
                        ),
                      ],
                    ),
                  ),
                ),
              if (!isKeyboardVisible)
                DiscoverNearbyPlayersSheet(
                  controller: _controller.sheetController,
                  initialChildSize: _controller.lastSheetSize,
                  minChildSize: DiscoverController.collapsedSize,
                  maxChildSize: DiscoverController.maxSize,
                  snapSizes: const [
                    DiscoverController.collapsedSize,
                    DiscoverController.initialSize,
                  ],
                  isSheetExpanded: _controller.isSheetExpanded,
                  paddingBottom: mq.padding.bottom,
                  onToggleSheet: _controller.toggleSheet,
                  players: activePlayers,
                  isLoading: _controller.isLoadingPlayers,
                  onPlayerTap: _openPlayerProfile,
                ),
            ],
          ),
        );
      },
    );
  }
}
