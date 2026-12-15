// Aba Community da loja: criação da comunidade (primeira vez), lista de canais,
// chat do canal e definições. O estado vive no StoreCommunityController.
import 'package:flutter/material.dart';
import '../../controllers/store/store_community_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/community/community_channel_chat_view.dart';
import '../../widgets/store/community/create_channel_dialog.dart';
import '../../widgets/store/community/store_community_form.dart';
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

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openCreateChannel() async {
    final created = await showCreateChannelDialog(context);
    if (created == null || !mounted) return;
    final err = await _controller.createChannel(created.name, category: created.category);
    if (err != null && mounted) _snack(err);
  }

  Future<void> _send() async {
    final err = await _controller.sendMessage();
    if (err != null) _snack(err);
  }

  Future<void> _deleteChannel() async {
    final channel = _controller.activeChannel;
    final err = await _controller.deleteChannel(channel);
    if (err != null) {
      _snack(err);
    } else {
      _snack('Channel #${channel.name} deleted.');
    }
  }

  Future<void> _openCommunitySettings() async {
    final c = _controller;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (pageContext) => Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(pageContext),
            ),
          ),
          body: StoreCommunityForm(
            title: 'Community settings',
            subtitle: 'Players see this name, image and description when they discover your community.',
            submitLabel: 'Save changes',
            initialName: c.storeName,
            initialDescription: c.communityDescription,
            initialGameId: c.communityGameId,
            currentIconUrl: c.communityIconUrl,
            onDelete: () => _confirmDeleteCommunity(pageContext),
            onSubmit: (v) async {
              final err = await c.updateCommunity(
                name: v.name,
                description: v.description,
                gameId: v.gameId,
                iconFile: v.iconFile,
              );
              if (err == null && pageContext.mounted) {
                Navigator.pop(pageContext);
                _snack('Community updated.');
              }
              return err;
            },
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDeleteCommunity(BuildContext pageContext) async {
    final ok = await showDialog<bool>(
      context: pageContext,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete community?',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        content: const Text(
          'All channels, messages and members will be removed. '
          'You can create a new community afterwards.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.errorRed)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final err = await _controller.deleteCommunity();
    if (err != null) {
      _snack(err);
      return;
    }
    if (pageContext.mounted) Navigator.pop(pageContext);
    _snack('Community deleted.');
  }

  Widget _buildSetup() => StoreCommunityForm(
        key: const ValueKey('setup'),
        title: 'Create your community',
        subtitle: 'Give your players a place to chat, get announcements and organise games. '
            'You can change everything later.',
        submitLabel: 'Create community',
        initialName: _controller.suggestedName,
        onSubmit: (v) => _controller.createCommunity(
          name: v.name,
          description: v.description,
          gameId: v.gameId,
          iconFile: v.iconFile,
        ),
      );

  void _openChannelDetails() {
    if (_controller.activeChannel.id.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoreChannelDetailsScreen(
          channel: _controller.activeChannel,
          members: _controller.members,
          messages: _controller.activeChannelMessages,
          onDeleteChannel: _controller.channels.length > 1 ? _deleteChannel : null,
        ),
      ),
    );
  }

  Widget _buildLoading() => const Center(
        key: ValueKey('loading'),
        child: CircularProgressIndicator(color: AppColors.accentCyan),
      );

  Widget _buildError(String message) => Center(
        key: const ValueKey('error'),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, color: AppColors.textMuted, size: 40),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _controller.refresh,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPurple,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );

  Widget _buildContent() {
    final c = _controller;
    if (c.needsSetup) return _buildSetup();
    if (c.isLoading && !c.hasCommunity) return _buildLoading();
    if (!c.hasCommunity) return _buildError(c.error ?? 'Could not load the community.');

    if (c.showingChannelsList || c.channels.isEmpty) {
      return StoreChannelsView(
        key: const ValueKey('channels'),
        storeName: c.storeName,
        channels: c.channels,
        selectedChannelId: c.selectedChannelId,
        onlineCount: c.onlineCount,
        totalMembers: c.totalMembers,
        onChannelSelected: c.selectChannel,
        onAddChannelTap: _openCreateChannel,
        onSettingsTap: _openCommunitySettings,
      );
    }

    return CommunityChannelChatView(
      key: ValueKey('chat_${c.selectedChannelId}'),
      channel: c.activeChannel,
      memberCount: c.totalMembers,
      messages: c.activeChannelMessages,
      messageController: c.messageController,
      onBackToChannels: c.showChannelsList,
      onChannelDetailsTap: _openChannelDetails,
      onSend: _send,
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
          child: _buildContent(),
        ),
      ),
    );
  }
}
