import 'package:flutter/material.dart';
import '../../models/store/store_profile_data.dart';
import '../../screens/player/profile_screen.dart';
import '../../screens/store/store_profile_screen.dart';
import '../../services/shared/auth_services.dart';
import '../../theme/app_colors.dart';

/// Shared screen to view/search community members using the same card style
/// as the nearby players list, and allow the owner to remove members.
class CommunityMembersScreen extends StatefulWidget {
  final String communityName;
  final bool isOwner;
  final int? currentUserId;
  final List<dynamic> initialMembers;
  final Future<List<dynamic>> Function()? onReloadMembers;
  final Future<bool> Function(int memberId)? onRemoveMember;

  const CommunityMembersScreen({
    super.key,
    required this.communityName,
    required this.isOwner,
    this.currentUserId,
    this.initialMembers = const [],
    this.onReloadMembers,
    this.onRemoveMember,
  });

  @override
  State<CommunityMembersScreen> createState() => _CommunityMembersScreenState();
}

class _CommunityMembersScreenState extends State<CommunityMembersScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  late List<dynamic> _members;
  String _searchQuery = '';
  bool _isLoading = false;
  int? _removingMemberId;

  @override
  void initState() {
    super.initState();
    _members = List<dynamic>.from(widget.initialMembers);
    _reloadMembers();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  int? _parseId(dynamic raw) {
    if (raw is int) return raw;
    if (raw == null) return null;
    return int.tryParse(raw.toString());
  }

  Future<void> _reloadMembers() async {
    if (widget.onReloadMembers == null) return;
    setState(() => _isLoading = true);
    try {
      final list = await widget.onReloadMembers!();
      if (!mounted) return;
      setState(() {
        _members = List<dynamic>.from(list);
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<dynamic> get _filteredMembers {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _members;

    return _members.where((item) {
      final map = item is Map
          ? Map<String, dynamic>.from(item)
          : <String, dynamic>{};
      final name = (map['name'] ?? '').toString().toLowerCase();
      final username = (map['username'] ?? '').toString().toLowerCase();
      return name.contains(query) || username.contains(query);
    }).toList();
  }

  /// Conta de loja (account_type_id = 2) → abre o perfil da loja.
  bool _isStoreMember(Map<String, dynamic> map) {
    final raw = map['is_store'];
    return raw == true || raw == 1 || raw?.toString() == '1' || _parseId(map['account_type_id']) == 2;
  }

  void _openMemberProfile({
    required int? memberId,
    required String name,
    required String username,
    String? avatarUrl,
    bool isStore = false,
  }) {
    if (isStore && memberId != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StoreProfileScreen(
            storeData: StoreProfileData.placeholder(name: name, userId: memberId),
            showBackButton: true,
          ),
        ),
      );
      return;
    }
    final effectiveCurrentId = widget.currentUserId ?? AuthService.currentUserId;
    final isSelf = memberId != null &&
        effectiveCurrentId != null &&
        memberId == effectiveCurrentId;

    final trimmedUsername = username.trim();
    final cleanHandle = trimmedUsername.isNotEmpty
        ? (trimmedUsername.startsWith('@')
            ? trimmedUsername
            : '@$trimmedUsername')
        : '@${name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '')}';

    final trimmedAvatar = avatarUrl?.trim();
    final resolvedAvatar = (trimmedAvatar != null && trimmedAvatar.isNotEmpty)
        ? trimmedAvatar
        : 'https://i.pravatar.cc/150?img=47';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          userId: memberId,
          name: name,
          handleAndLocation: cleanHandle,
          avatarUrl: resolvedAvatar,
          showBackButton: !isSelf,
        ),
      ),
    );
  }

  Future<void> _confirmAndRemove(int memberId, String displayName) async {
    if (!widget.isOwner ||
        widget.onRemoveMember == null ||
        _removingMemberId != null) {
      return;
    }

    final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: const Text(
              'Remove player',
              style: TextStyle(color: AppColors.textPrimary),
            ),
            content: Text(
              'Are you sure you want to remove "$displayName" from "${widget.communityName}"?',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Remove'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed || !mounted) return;

    setState(() => _removingMemberId = memberId);
    try {
      final ok = await widget.onRemoveMember!(memberId);
      if (!mounted) return;
      if (ok) {
        setState(() {
          _members.removeWhere((raw) {
            if (raw is! Map) return false;
            return _parseId(raw['user_id'] ?? raw['id']) == memberId;
          });
        });
      }
    } finally {
      if (mounted) {
        setState(() => _removingMemberId = null);
      }
    }
  }

  // Builds the circular avatar following the same nearby player card pattern.
  Widget _buildMemberAvatar(String name, String? avatarUrl) {
    final trimmedUrl = avatarUrl?.trim();
    final hasNetworkAvatar = trimmedUrl != null &&
        trimmedUrl.isNotEmpty &&
        (trimmedUrl.startsWith('http://') ||
            trimmedUrl.startsWith('https://'));
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'P';

    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: ClipOval(
        child: hasNetworkAvatar
            ? Image.network(
                trimmedUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              )
            : Center(
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredMembers;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text(
          'Members · ${widget.communityName}',
          style: const TextStyle(color: AppColors.textPrimary),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search by name or @username...',
                hintStyle: const TextStyle(color: AppColors.textSecondary),
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.textSecondary,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: AppColors.textSecondary,
                        ),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.surfaceLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.cardBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.cardBorder),
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: Text(
                      'No members found.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final raw = items[index];
                      final map = raw is Map
                          ? Map<String, dynamic>.from(raw)
                          : <String, dynamic>{};
                      final memberId = _parseId(map['user_id'] ?? map['id']);
                      final name = (map['name'] ?? 'Player').toString();
                      final username = (map['username'] ?? '').toString();
                      final avatarUrl =
                          (map['avatar_url'] ?? map['avatarUrl'])?.toString();
                      final role = (map['role'] ?? 'MEMBER').toString();
                      final isStore = _isStoreMember(map);
                      final isOwnerRow = role.toUpperCase() == 'OWNER' ||
                          (widget.currentUserId != null &&
                              memberId == widget.currentUserId);
                      final canRemove =
                          widget.isOwner && memberId != null && !isOwnerRow;

                      final roleLabel = isStore
                          ? (role.toUpperCase() == 'OWNER' ? 'STORE · OWNER' : 'STORE')
                          : role.toUpperCase();
                      final subtitleText = username.isNotEmpty
                          ? '@$username · $roleLabel'
                          : roleLabel;

                      // Uses the same rounded card layout as nearby player list items
                      // and navigates directly to the tapped member's profile.
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _openMemberProfile(
                          memberId: memberId,
                          name: name,
                          username: username,
                          avatarUrl: avatarUrl,
                          isStore: isStore,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceLight,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Row(
                            children: [
                              _buildMemberAvatar(name, avatarUrl),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppColors.textPrimary,
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        if (isStore) ...[
                                          const SizedBox(width: 6),
                                          const Icon(Icons.storefront_rounded,
                                              color: AppColors.accentCyan, size: 15),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      subtitleText,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (canRemove)
                                TextButton(
                                  onPressed: _removingMemberId == memberId
                                      ? null
                                      : () => _confirmAndRemove(memberId, name),
                                  child: _removingMemberId == memberId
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
                              else if (role.toUpperCase() == 'OWNER')
                                const Chip(
                                  label: Text('Owner'),
                                  visualDensity: VisualDensity.compact,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}