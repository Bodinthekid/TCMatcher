import 'package:flutter/material.dart';
import '../../../models/player/player_community_models.dart';
import '../../../theme/app_colors.dart';
import 'community_search_pill.dart';
import 'dm_active_card.dart';
import 'dm_thread_tile.dart';

class CommunityDmsPanel extends StatefulWidget {
  final List<DirectMessageThread> threads;
  final ValueChanged<DirectMessageThread> onThreadTap;

  const CommunityDmsPanel({super.key, required this.threads, required this.onThreadTap});

  @override
  State<CommunityDmsPanel> createState() => _CommunityDmsPanelState();
}

class _CommunityDmsPanelState extends State<CommunityDmsPanel> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final active = widget.threads.where((t) => t.statusColor != AppColors.statusOffline).toList();
    final filtered = widget.threads.where((t) {
      if (query.isEmpty) return true;
      return t.playerName.toLowerCase().contains(query) ||
          t.username.toLowerCase().contains(query) ||
          t.lastMessagePreview.toLowerCase().contains(query);
    }).toList();

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(22)),
        border: Border(top: BorderSide(color: AppColors.cardBorder), left: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Messages', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                CommunitySearchPill(controller: _searchController, hintText: 'Search DMs', onChanged: (_) => setState(() {})),
              ],
            ),
          ),
          if (active.isNotEmpty && query.isEmpty)
            SizedBox(
              height: 94,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                scrollDirection: Axis.horizontal,
                itemCount: active.length,
                itemBuilder: (_, i) => DmActiveCard(thread: active[i], onTap: () => widget.onThreadTap(active[i])),
              ),
            ),
          const Divider(color: AppColors.cardBorder, height: 1),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No conversations found', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => DmThreadTile(thread: filtered[i], onTap: () => widget.onThreadTap(filtered[i])),
                  ),
          ),
        ],
      ),
    );
  }
}
