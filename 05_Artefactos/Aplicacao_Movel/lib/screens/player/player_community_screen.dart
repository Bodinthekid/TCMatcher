import 'package:flutter/material.dart';
import '../../controllers/player/player_community_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/community/community_join_store_sheet.dart';
import '../../widgets/player/community/player_community_active_view.dart';

class PlayerCommunityScreen extends StatefulWidget {
  const PlayerCommunityScreen({super.key});

  @override
  State<PlayerCommunityScreen> createState() => _PlayerCommunityScreenState();
}

class _PlayerCommunityScreenState extends State<PlayerCommunityScreen> {
  final _controller = PlayerCommunityController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openJoinStoreSheet() {
    showJoinStoreCommunitySheet(
      context: context,
      availableStores: _controller.availableStoresToJoin,
      onJoinStore: _controller.joinStore,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: PlayerCommunityActiveView(
              stores: _controller.stores,
              dmThreads: _controller.dmThreads,
              selectedStore: _controller.selectedStore,
              selectedStoreId: _controller.selectedStoreId,
              activeChannel: _controller.activeChannel,
              activeChannelId: _controller.activeChannelId,
              activeDm: _controller.activeDm,
              messageController: _controller.messageController,
              onBackFromDm: _controller.closeDm,
              onSendDm: _controller.sendDmMessage,
              onBackFromChannel: _controller.closeChannel,
              onSendChannel: _controller.sendChannelMessage,
              onSelectDms: _controller.selectDms,
              onSelectStore: _controller.selectStore,
              onDiscoverStoresTap: _openJoinStoreSheet,
              onThreadTap: _controller.openDm,
              onChannelSelected: _controller.selectChannel,
            ),
          ),
        ),
      ),
    );
  }
}
