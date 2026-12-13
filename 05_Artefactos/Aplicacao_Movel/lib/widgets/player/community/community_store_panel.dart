// Painel de uma comunidade: categorias e canais.
import 'package:flutter/material.dart';
import '../../../models/player/player_community_models.dart';
import '../../../models/store/store_community_models.dart';
import '../../../theme/app_colors.dart';
import 'community_channel_category_section.dart';
import 'community_store_header.dart';

class CommunityStorePanel extends StatefulWidget {
  final PlayerStoreCommunity store;
  final String? selectedChannelId;
  final ValueChanged<CommunityChannel> onChannelSelected;

  const CommunityStorePanel({
    super.key,
    required this.store,
    required this.selectedChannelId,
    required this.onChannelSelected,
  });

  @override
  State<CommunityStorePanel> createState() => _CommunityStorePanelState();
}

class _CommunityStorePanelState extends State<CommunityStorePanel> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _collapsedCategories = {};

  @override
  void didUpdateWidget(covariant CommunityStorePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store.id != widget.store.id) {
      _searchController.clear();
      _collapsedCategories.clear();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final Map<String, List<CommunityChannel>> grouped = {};
    for (final c in widget.store.channels) {
      if (query.isEmpty ||
          c.name.toLowerCase().contains(query) ||
          c.topic.toLowerCase().contains(query)) {
        grouped.putIfAbsent(c.category, () => []).add(c);
      }
    }

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(22)),
        border: Border(
          top: BorderSide(color: AppColors.cardBorder),
          left: BorderSide(color: AppColors.cardBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CommunityStoreHeader(
            store: widget.store,
            searchController: _searchController,
            onSearchChanged: (_) => setState(() {}),
          ),
          const Divider(color: AppColors.cardBorder, height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: grouped.entries.map((entry) {
                final collapsed = _collapsedCategories.contains(entry.key);
                return CommunityChannelCategorySection(
                  category: entry.key,
                  channels: entry.value,
                  selectedChannelId: widget.selectedChannelId,
                  isCollapsed: collapsed,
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
