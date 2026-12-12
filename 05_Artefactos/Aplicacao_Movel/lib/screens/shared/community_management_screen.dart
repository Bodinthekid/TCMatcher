import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import 'community_members_screen.dart';

/// Shared community management/options screen:
/// - Owner (`isOwner == true`): edit community name/description/privacy,
///   open members list (search & remove), and delete community.
/// - Member (`isOwner == false`): open members list (search & view) and leave community.
class CommunityManagementScreen extends StatefulWidget {
  final int communityId;
  final String initialName;
  final String initialDescription;
  final bool initialIsPrivate;
  final bool isOwner;
  final int? currentUserId;
  final List<dynamic> initialMembers;
  final Future<bool> Function(
    String name,
    String description,
    bool isPrivate,
  )? onSaveDetails;
  final Future<List<dynamic>> Function()? onReloadMembers;
  final Future<bool> Function(int memberId)? onRemoveMember;
  final Future<bool> Function()? onDeleteCommunity;
  final Future<bool> Function()? onLeaveCommunity;

  const CommunityManagementScreen({
    super.key,
    required this.communityId,
    required this.initialName,
    this.initialDescription = '',
    this.initialIsPrivate = false,
    required this.isOwner,
    this.currentUserId,
    this.initialMembers = const [],
    this.onSaveDetails,
    this.onReloadMembers,
    this.onRemoveMember,
    this.onDeleteCommunity,
    this.onLeaveCommunity,
  });

  @override
  State<CommunityManagementScreen> createState() =>
      _CommunityManagementScreenState();
}

class _CommunityManagementScreenState extends State<CommunityManagementScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;

  late bool _isPrivate;
  late List<dynamic> _members;
  bool _isSaving = false;
  bool _isFinishingAction = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _descCtrl = TextEditingController(text: widget.initialDescription);
    _isPrivate = widget.initialIsPrivate;
    _members = List<dynamic>.from(widget.initialMembers);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _openMembersScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CommunityMembersScreen(
          communityName: _nameCtrl.text.trim().isEmpty
              ? widget.initialName
              : _nameCtrl.text.trim(),
          isOwner: widget.isOwner,
          currentUserId: widget.currentUserId,
          initialMembers: _members,
          onReloadMembers: widget.onReloadMembers == null
              ? null
              : () async {
                  final updated = await widget.onReloadMembers!();
                  if (mounted) {
                    setState(() => _members = List<dynamic>.from(updated));
                  }
                  return updated;
                },
          onRemoveMember: widget.onRemoveMember,
        ),
      ),
    );
  }

  Future<void> _handleSave() async {
    if (!widget.isOwner || widget.onSaveDetails == null || _isSaving) return;

    final name = _nameCtrl.text.trim();
    if (name.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid community name.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final ok = await widget.onSaveDetails!(
        name,
        _descCtrl.text.trim(),
        _isPrivate,
      );
      if (!mounted) return;
      if (ok) {
        Navigator.pop(context, 'updated');
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _handleDelete() async {
    if (!widget.isOwner ||
        widget.onDeleteCommunity == null ||
        _isFinishingAction) {
      return;
    }

    final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: const Text(
              'Delete community',
              style: TextStyle(color: AppColors.textPrimary),
            ),
            content: Text(
              'Are you sure you want to delete "${widget.initialName}"?',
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
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed || !mounted) return;

    setState(() => _isFinishingAction = true);
    try {
      final ok = await widget.onDeleteCommunity!();
      if (!mounted) return;
      if (ok) {
        Navigator.pop(context, 'deleted');
      }
    } finally {
      if (mounted) {
        setState(() => _isFinishingAction = false);
      }
    }
  }

  Future<void> _handleLeave() async {
    if (widget.isOwner ||
        widget.onLeaveCommunity == null ||
        _isFinishingAction) {
      return;
    }

    final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: const Text(
              'Leave community',
              style: TextStyle(color: AppColors.textPrimary),
            ),
            content: Text(
              'Are you sure you want to leave "${widget.initialName}"?',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Leave'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed || !mounted) return;

    setState(() => _isFinishingAction = true);
    try {
      final ok = await widget.onLeaveCommunity!();
      if (!mounted) return;
      if (ok) {
        Navigator.pop(context, 'left');
      }
    } finally {
      if (mounted) {
        setState(() => _isFinishingAction = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _isSaving || _isFinishingAction;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text(
          widget.isOwner ? 'Edit community' : 'Community options',
          style: const TextStyle(color: AppColors.textPrimary),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.isOwner) ...[
            TextField(
              controller: _nameCtrl,
              enabled: !busy,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                labelText: 'Community name',
                labelStyle: const TextStyle(color: AppColors.textSecondary),
                filled: true,
                fillColor: AppColors.surfaceLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descCtrl,
              enabled: !busy,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                labelText: 'Description',
                labelStyle: const TextStyle(color: AppColors.textSecondary),
                filled: true,
                fillColor: AppColors.surfaceLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Private community',
                style: TextStyle(color: AppColors.textPrimary),
              ),
              value: _isPrivate,
              onChanged: busy ? null : (v) => setState(() => _isPrivate = v),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: busy ? null : _handleSave,
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_isSaving ? 'Saving...' : 'Save changes'),
            ),
            const Divider(color: Colors.white24, height: 32),
          ],
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: ListTile(
              leading: const Icon(
                Icons.group_outlined,
                color: AppColors.textPrimary,
              ),
              title: const Text(
                'Members list',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                widget.isOwner
                    ? 'Search players by name or @username and remove members'
                    : 'View players in this community and search by name or @username',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
              onTap: busy ? null : _openMembersScreen,
            ),
          ),
          const Divider(color: Colors.white24, height: 32),
          if (widget.isOwner && widget.onDeleteCommunity != null)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.redAccent,
                side: const BorderSide(color: Colors.redAccent),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: busy ? null : _handleDelete,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete community'),
            )
          else if (!widget.isOwner && widget.onLeaveCommunity != null)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.redAccent,
                side: const BorderSide(color: Colors.redAccent),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: busy ? null : _handleLeave,
              icon: const Icon(Icons.logout),
              label: const Text('Leave community'),
            ),
        ],
      ),
    );
  }
}