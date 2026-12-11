import 'package:flutter/material.dart';
import '../../../models/player/player_community_models.dart';
import '../../../theme/app_colors.dart';
import 'community_dm_rail_icon.dart';
import 'rail_item_button.dart';

class CommunityServerRail extends StatelessWidget {
  final List<PlayerStoreCommunity> stores;
  final String? selectedStoreId;
  final int unreadDmCount;
  final VoidCallback onSelectDms;
  final ValueChanged<PlayerStoreCommunity> onSelectStore;
  final VoidCallback onDiscoverStoresTap;

  const CommunityServerRail({
    super.key,
    required this.stores,
    required this.selectedStoreId,
    required this.unreadDmCount,
    required this.onSelectDms,
    required this.onSelectStore,
    required this.onDiscoverStoresTap,
  });

  Widget _buildInitialsBox(PlayerStoreCommunity store, bool isSelected) =>
      Container(
        color: isSelected
            ? store.accentColor
            : store.accentColor.withValues(alpha: 0.22),
        alignment: Alignment.center,
        child: Text(
          store.initials,
          style: TextStyle(
            color: isSelected ? Colors.white : store.accentColor,
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
      );

  Widget _buildStoreIcon(PlayerStoreCommunity store, bool isSelected) {
    if (store.iconUrl == null) return _buildInitialsBox(store, isSelected);
    return Image.network(
      store.iconUrl!,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _buildInitialsBox(store, isSelected),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDmsSelected = selectedStoreId == null;
    return Container(
      width: 68,
      color: AppColors.background,
      child: Column(
        children: [
          const SizedBox(height: 10),
          // DMs: fixo no topo.
          RailItemButton(
            isSelected: isDmsSelected,
            hasUnread: unreadDmCount > 0,
            onTap: onSelectDms,
            child: CommunityDmRailIcon(
              isSelected: isDmsSelected,
              hasUnread: unreadDmCount > 0,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Divider(
              color: AppColors.cardBorder,
              height: 1,
              thickness: 1.2,
            ),
          ),
          // Lista de comunidades com scroll normal.
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: stores.length,
              itemBuilder: (context, index) {
                final store = stores[index];
                final selected = selectedStoreId == store.id;

                return Padding(
                  key: ValueKey('rail_store_${store.id}'),
                  padding: const EdgeInsets.only(bottom: 6),
                  child: RailItemButton(
                    isSelected: selected,
                    hasUnread: store.unreadCount > 0,
                    onTap: () => onSelectStore(store),
                    child: _buildStoreIcon(store, selected),
                  ),
                );
              },
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Divider(
              color: AppColors.cardBorder,
              height: 1,
              thickness: 1.2,
            ),
          ),
          // Botão "+": fixo no fundo, fora da lista.
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: RailItemButton(
              isSelected: false,
              hasUnread: false,
              onTap: onDiscoverStoresTap,
              child: const ColoredBox(
                color: AppColors.surfaceLight,
                child: Icon(
                  Icons.add_rounded,
                  color: AppColors.accentCyan,
                  size: 24,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}