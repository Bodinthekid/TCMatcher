import 'package:flutter/material.dart';
import '../../controllers/player/discover_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/discover/discover_map_preview.dart';
import '../../widgets/player/discover/discover_nearby_players_sheet.dart';
import '../../widgets/player/discover/discover_top_panel.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final _controller = DiscoverController();
  final Widget _mapWidget = const DiscoverMapPreview();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.jumpToCollapsed();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final mq = MediaQuery.of(context);
    final isKeyboardVisible =
        mq.viewInsets.bottom > 0 || _controller.searchFocusNode.hasFocus;

    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) => Scaffold(
        backgroundColor: AppColors.background,
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(child: _mapWidget),
            DiscoverTopPanel(
              searchFocusNode: _controller.searchFocusNode,
              isTopExpanded: _controller.isTopExpanded,
              selectedGameFilters: _controller.selectedGameFilters,
              availableToPlay: _controller.availableToPlay,
              onToggleTopPanel: _controller.toggleTopPanel,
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
                players: _controller.nearbyPlayers,
                isLoading: _controller.isLoadingPlayers,
              ),
          ],
        ),
      ),
    );
  }
}
