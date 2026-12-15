// Folha com os membros de uma comunidade; o dono pode retirar membros.
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/dialog_helpers.dart';

Future<void> showCommunityMembersSheet({
  required BuildContext context,
  required String communityName,
  required List<dynamic> members,
  required bool isOwner,
  required int? currentUserId,
  required Future<bool> Function(int memberId) onRemoveMember,
}) async {
  final searchCtrl = TextEditingController();
  String query = '';
  List<dynamic> localMembers = List<dynamic>.from(members);
  int? removingId;

  int? parseId(dynamic raw) {
    if (raw is int) return raw;
    if (raw == null) return null;
    return int.tryParse(raw.toString());
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final filtered = localMembers.where((item) {
          if (query.trim().isEmpty) return true;
          final map = item is Map
              ? Map<String, dynamic>.from(item)
              : <String, dynamic>{};
          final name = (map['name'] ?? '').toString().toLowerCase();
          final username = (map['username'] ?? '').toString().toLowerCase();
          final q = query.trim().toLowerCase();
          return name.contains(q) || username.contains(q);
        }).toList();

        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.65,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Members · $communityName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: searchCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search by name or @username...',
                    hintStyle: const TextStyle(color: Colors.white54),
                    prefixIcon: const Icon(Icons.search, color: Colors.white70),
                    suffixIcon: query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, color: Colors.white70),
                            onPressed: () {
                              searchCtrl.clear();
                              setModalState(() => query = '');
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
                  onChanged: (value) => setModalState(() => query = value),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(
                          child: Text(
                            'No members found.',
                            style: TextStyle(color: Colors.white70),
                          ),
                        )
                      : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const Divider(
                            color: Colors.white12,
                            height: 1,
                          ),
                          itemBuilder: (_, index) {
                            final raw = filtered[index];
                            final map = raw is Map
                                ? Map<String, dynamic>.from(raw)
                                : <String, dynamic>{};
                            final memberId =
                                parseId(map['user_id'] ?? map['id']);
                            final name = (map['name'] ?? 'User').toString();
                            final username = (map['username'] ?? '').toString();
                            final role = (map['role'] ?? 'MEMBER').toString();
                            final isTargetOwner =
                                role.toUpperCase() == 'OWNER' ||
                                    (currentUserId != null &&
                                        memberId == currentUserId);
                            final canKick =
                                isOwner && memberId != null && !isTargetOwner;

                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 4,
                              ),
                              title: Text(
                                name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                username.isNotEmpty ? '@$username' : role,
                                style: const TextStyle(color: Colors.white70),
                              ),
                              trailing: canKick
                                  ? TextButton(
                                      onPressed: removingId == memberId
                                          ? null
                                          : () async {
                                              setModalState(
                                                () => removingId = memberId,
                                              );
                                              final ok =
                                                  await onRemoveMember(memberId);
                                              if (!ctx.mounted) return;
                                              setModalState(() {
                                                removingId = null;
                                                if (ok) {
                                                  localMembers.removeWhere(
                                                    (m) =>
                                                        m is Map &&
                                                        parseId(m['user_id'] ??
                                                                m['id']) ==
                                                            memberId,
                                                  );
                                                }
                                              });
                                            },
                                      child: removingId == memberId
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Text(
                                              'Remove',
                                              style: TextStyle(
                                                color: Colors.redAccent,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                    )
                                  : (role.toUpperCase() == 'OWNER'
                                      ? const Chip(
                                          label: Text('Owner'),
                                          visualDensity: VisualDensity.compact,
                                        )
                                      : null),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  WidgetsBinding.instance.addPostFrameCallback((_) {
    disposeAfterDialog([searchCtrl]);
  });
}