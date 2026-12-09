import 'package:flutter/material.dart';
import '../../controllers/store/store_community_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/community/community_channel_chat_view.dart';
import '../../widgets/store/community/create_channel_dialog.dart';
import '../../widgets/store/community/store_channels_view.dart';
import 'store_channel_details_screen.dart';

class StoreCommunityScreen extends StatefulWidget {
  const StoreCommunityScreen({super.key});

  @override
  State<StoreCommunityScreen> createState() => _StoreCommunityScreenState();
}

class _StoreCommunityScreenState extends State<StoreCommunityScreen> {
  final _controller = StoreCommunityController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openCreateChannel() async {
    final created = await showCreateChannelDialog(context);
    if (created != null && mounted) _controller.addChannel(created);
  }

  void _openChannelDetails() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoreChannelDetailsScreen(
          channel: _controller.activeChannel,
          members: _controller.members,
          messages: _controller.activeChannelMessages,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) => Scaffold(
        backgroundColor: AppColors.background,
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: _controller.showingChannelsList
              ? StoreChannelsView(
                  key: const ValueKey('channels'),
                  storeName: _controller.storeName,
                  channels: _controller.channels,
                  selectedChannelId: _controller.selectedChannelId,
                  onlineCount: _controller.onlineCount,
                  totalMembers: _controller.totalMembers,
                  onChannelSelected: _controller.selectChannel,
                  onAddChannelTap: _openCreateChannel,
                )
              : CommunityChannelChatView(
                  key: ValueKey('chat_${_controller.selectedChannelId}'),
                  channel: _controller.activeChannel,
                  memberCount: _controller.totalMembers,
                  messages: _controller.messages,
                  messageController: _controller.messageController,
                  onBackToChannels: _controller.showChannelsList,
                  onChannelDetailsTap: _openChannelDetails,
                  onSend: _controller.sendMessage,
                ),
        ),
      ),
    );
  }
}
