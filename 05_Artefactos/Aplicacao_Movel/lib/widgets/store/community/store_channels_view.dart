// Lista de canais da comunidade da loja, por categoria.
import 'package:flutter/material.dart';
import '../../../models/store/store_community_models.dart';
import '../../../theme/app_colors.dart';
import '../../player/community/community_channel_category_section.dart';
import 'store_channels_header.dart';

class StoreChannelsView extends StatefulWidget {
  final String storeName;
  final List<CommunityChannel> channels;
  final String selectedChannelId;
  final int onlineCount;
  final int totalMembers;
  final ValueChanged<CommunityChannel> onChannelSelected;
  final VoidCallback onAddChannelTap;
  final VoidCallback? onSettingsTap;

  const StoreChannelsView({
    super.key,
    required this.storeName,
    required this.channels,
    required this.selectedChannelId,
    required this.onlineCount,
    required this.totalMembers,
    required this.onChannelSelected,
    required this.onAddChannelTap,
    this.onSettingsTap,
  });

  @override
  State<StoreChannelsView> createState() => _StoreChannelsViewState();
}

class _StoreChannelsViewState extends State<StoreChannelsView> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _collapsedCategories = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final Map<String, List<CommunityChannel>> grouped = {};
    for (final c in widget.channels) {
      if (query.isEmpty ||
          c.name.toLowerCase().contains(query) ||
          c.topic.toLowerCase().contains(query)) {
        grouped.putIfAbsent(c.category, () => []).add(c);
      }
    }

    return Container(
      color: AppColors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StoreChannelsHeader(
            storeName: widget.storeName,
            onlineCount: widget.onlineCount,
            totalMembers: widget.totalMembers,
            searchController: _searchController,
            onSearchChanged: (_) => setState(() {}),
            onAddChannelTap: widget.onAddChannelTap,
            onSettingsTap: widget.onSettingsTap,
          ),
          const Divider(color: AppColors.cardBorder, height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: grouped.entries.map((entry) {
                final collapsed = _collapsedCategories.contains(entry.key);
                return CommunityChannelCategorySection(
                  category: entry.key,
                  channels: entry.value,
                  selectedChannelId: widget.selectedChannelId,
                  isCollapsed: collapsed,
                  horizontalPadding: 18,
                  onToggleCollapse: () => setState(() => collapsed
                      ? _collapsedCategories.remove(entry.key)
                      : _collapsedCategories.add(entry.key)),
                  onChannelSelected: widget.onChannelSelected,
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
