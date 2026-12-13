import 'package:flutter/material.dart';
import '../../models/store/store_community_models.dart';
import '../../theme/app_colors.dart';
import '../../widgets/store/community/channel_details_header.dart';
import '../../widgets/store/community/channel_links_tab.dart';
import '../../widgets/store/community/channel_media_tab.dart';
import '../../widgets/store/community/channel_members_tab.dart';
import '../../widgets/store/community/channel_pinned_tab.dart';

class StoreChannelDetailsScreen extends StatefulWidget {
  final CommunityChannel channel;
  final List<CommunityMember> members;
  final List<CommunityMessage> messages;

  /// Só a loja dona da comunidade pode apagar canais.
  final Future<void> Function()? onDeleteChannel;

  const StoreChannelDetailsScreen({
    super.key,
    required this.channel,
    required this.members,
    required this.messages,
    this.onDeleteChannel,
  });

  @override
  State<StoreChannelDetailsScreen> createState() =>
      _StoreChannelDetailsScreenState();
}

class _StoreChannelDetailsScreenState extends State<StoreChannelDetailsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(length: 4, vsync: this);
  bool _isMuted = false;

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Delete #${widget.channel.name}?',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        content: const Text('All messages in this channel will be removed.',
            style: TextStyle(color: AppColors.textSecondary)),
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
    if (ok != true || !mounted) return;
    final onDelete = widget.onDeleteChannel!;
    Navigator.pop(context);
    await onDelete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (widget.onDeleteChannel != null)
            IconButton(
              tooltip: 'Delete channel',
              onPressed: _confirmDelete,
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.errorRed),
            ),
          IconButton(
            onPressed: () => setState(() => _isMuted = !_isMuted),
            icon: Icon(
              _isMuted ? Icons.notifications_off_outlined : Icons.notifications_none_rounded,
              color: _isMuted ? AppColors.textMuted : Colors.white,
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ChannelDetailsHeader(channel: widget.channel),
          TabBar(
            controller: _tabController,
            indicatorColor: AppColors.primaryPurple,
            indicatorWeight: 2.5,
            labelColor: Colors.white,
            unselectedLabelColor: AppColors.textMuted,
            dividerColor: AppColors.cardBorder,
            labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            tabs: const [
              Tab(text: 'Members'),
              Tab(text: 'Media'),
              Tab(text: 'Pinned'),
              Tab(text: 'Links'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                ChannelMembersTab(members: widget.members),
                ChannelMediaTab(channelName: widget.channel.name, messages: widget.messages),
                ChannelPinnedTab(messages: widget.messages),
                ChannelLinksTab(channelName: widget.channel.name, messages: widget.messages),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
