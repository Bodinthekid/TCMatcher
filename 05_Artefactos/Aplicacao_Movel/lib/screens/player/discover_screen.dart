import 'package:flutter/material.dart';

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

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onControllerChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _controller.jumpToCollapsed();
      }
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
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
    final isKeyboardVisible =
        mq.viewInsets.bottom > 0 || _controller.searchFocusNode.hasFocus;

    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) {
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