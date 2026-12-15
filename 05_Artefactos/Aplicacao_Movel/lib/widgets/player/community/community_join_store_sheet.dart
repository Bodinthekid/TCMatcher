// Folha "Discover" para procurar e entrar em comunidades (incluindo as das lojas).
import 'package:flutter/material.dart';
import '../../../models/player/player_community_models.dart';
import '../../../theme/app_colors.dart';

void showJoinStoreCommunitySheet({
  required BuildContext context,
  required List<PlayerStoreCommunity> availableStores,
  required ValueChanged<PlayerStoreCommunity> onJoinStore,
  ValueChanged<PlayerStoreCommunity>? onRequestJoinPrivateStore,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _JoinStoreCommunitySheet(
      availableStores: availableStores,
      onJoinStore: onJoinStore,
      onRequestJoinPrivateStore: onRequestJoinPrivateStore,
    ),
  );
}

class _JoinStoreCommunitySheet extends StatefulWidget {
  final List<PlayerStoreCommunity> availableStores;
  final ValueChanged<PlayerStoreCommunity> onJoinStore;
  final ValueChanged<PlayerStoreCommunity>? onRequestJoinPrivateStore;

  const _JoinStoreCommunitySheet({
    required this.availableStores,
    required this.onJoinStore,
    this.onRequestJoinPrivateStore,
  });

  @override
  State<_JoinStoreCommunitySheet> createState() =>
      _JoinStoreCommunitySheetState();
}

class _JoinStoreCommunitySheetState extends State<_JoinStoreCommunitySheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normalizedQuery = _query.trim().toLowerCase();
    final filteredStores = widget.availableStores.where((store) {
      if (normalizedQuery.isEmpty) return true;
      return store.name.toLowerCase().contains(normalizedQuery);
    }).toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.68,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Join Store Communities',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search community by name...',
                  hintStyle: const TextStyle(color: AppColors.textSecondary),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.textSecondary,
                  ),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.close,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: filteredStores.isEmpty
                    ? const Center(
                        child: Text(
                          'No communities found.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    : ListView.builder(
                        itemCount: filteredStores.length,
                        itemBuilder: (context, index) {
                          final store = filteredStores[index];
                          final isPrivate = store.isPrivate;
                          final isPending = store.hasPendingJoinRequest;
                          final actionLabel = isPending
                              ? 'Pending'
                              : (isPrivate ? 'Request' : 'Join');

                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor:
                                  store.accentColor.withValues(alpha: 0.2),
                              child: Text(
                                store.initials,
                                style: TextStyle(
                                  color: store.accentColor,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    store.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (store.isVerified)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 6),
                                    child: Icon(
                                      Icons.verified_rounded,
                                      size: 16,
                                      color: AppColors.accentCyan,
                                    ),
                                  ),
                                if (isPrivate)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 6),
                                    child: Icon(
                                      Icons.lock_outline,
                                      size: 16,
                                      color: Colors.amber,
                                    ),
                                  ),
                              ],
                            ),
                            subtitle: Text(
                              isPrivate
                                  ? (isPending
                                      ? 'Private · Awaiting creator approval'
                                      : 'Private · Requires creator approval')
                                  : '${store.memberCount} members',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            trailing: ElevatedButton(
                              onPressed: isPending
                                  ? null
                                  : () {
                                      if (isPrivate &&
                                          widget.onRequestJoinPrivateStore !=
                                              null) {
                                        widget.onRequestJoinPrivateStore!(store);
                                      } else {
                                        widget.onJoinStore(store);
                                      }
                                      Navigator.pop(context);
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryPurple,
                                foregroundColor: Colors.white,
                                elevation: 0,
                              ),
                              child: Text(actionLabel),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
