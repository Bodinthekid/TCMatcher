// Aba Community do jogador: barra lateral com as comunidades, canais, chat e DMs.
// Os dados vêm do PlayerCommunityController.
import 'package:flutter/material.dart';
import '../../controllers/player/player_community_controller.dart';
import '../../models/player/player_community_api_mapper.dart';
import '../../models/player/player_community_models.dart';
import '../../services/shared/auth_services.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/community/community_join_store_sheet.dart';
import '../../widgets/player/community/player_community_active_view.dart';
import '../shared/community_management_screen.dart';
import '../../utils/dialog_helpers.dart';

class PlayerCommunityScreen extends StatefulWidget {
  const PlayerCommunityScreen({super.key});

  @override
  State<PlayerCommunityScreen> createState() => _PlayerCommunityScreenState();
}

class _PlayerCommunityScreenState extends State<PlayerCommunityScreen> {
  final PlayerCommunityController _controller = PlayerCommunityController();

  ScaffoldMessengerState? _scaffoldMessenger;
  String? _lastShownError;
  bool _isDisposing = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scaffoldMessenger = ScaffoldMessenger.maybeOf(context);
  }

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onControllerChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _isDisposing || _initialized) return;
      _initialized = true;
      _controller.loadInitialData();
      _controller.initPolling();
    });
  }

  @override
  void dispose() {
    _isDisposing = true;
    _scaffoldMessenger = null;
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _showErrorSnackBar(String? err) {
    if (!mounted || _isDisposing) return;
    if (err != null && err.isNotEmpty && err != _lastShownError) {
      _lastShownError = err;
      final messenger = _scaffoldMessenger;
      if (messenger != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _isDisposing) return;
          messenger.showSnackBar(SnackBar(content: Text(err)));
        });
      }
    } else if (err == null) {
      _lastShownError = null;
    }
  }

  void _onControllerChanged() {
    _showErrorSnackBar(_controller.errorMessage);
  }

  Future<void> _refreshCommunities({String? preferredStoreId}) async {
    if (preferredStoreId != null && preferredStoreId.isNotEmpty) {
      _controller.selectedStoreId = preferredStoreId;
    }
    await _controller.loadInitialData();
  }

  void _openJoinStoreSheet() {
    if (!mounted || _isDisposing) return;
    showJoinStoreCommunitySheet(
      context: context,
      availableStores: _controller.availableStoresToJoin,
      onJoinStore: _controller.joinStore,
    );
  }

  Future<void> _openCreateCommunityDialog() async {
    if (!mounted || _isDisposing) return;

    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool isPrivate = false;

    final created = await showDialog<bool>(
          context: context,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setModalState) => AlertDialog(
              backgroundColor: AppColors.surface,
              title: const Text(
                'New community',
                style: TextStyle(color: Colors.white),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      autofocus: true,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Community name',
                      ),
                    ),
                    TextField(
                      controller: descCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Private community',
                        style: TextStyle(color: Colors.white),
                      ),
                      value: isPrivate,
                      onChanged: (v) => setModalState(() => isPrivate = v),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final ok = await _controller.createCommunity(
                      name: nameCtrl.text,
                      description: descCtrl.text,
                      isPrivate: isPrivate,
                    );
                    if (ok && ctx.mounted) {
                      Navigator.pop(ctx, true);
                    }
                  },
                  child: const Text('Create'),
                ),
              ],
            ),
          ),
        ) ??
        false;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Só depois de o diálogo acabar de fechar (evita o erro _dependents.isEmpty)
      disposeAfterDialog([nameCtrl, descCtrl]);
    });

    if (!created || !mounted || _isDisposing) return;

    final newId = _controller.lastSelectedCommunityId?.toString();
    await _refreshCommunities(preferredStoreId: newId);
  }

  Future<void> _handleOpenCommunityManagement(
    PlayerStoreCommunity store,
  ) async {
    if (!mounted || _isDisposing) return;

    final communityId = PlayerCommunityApiMapper.parseId(store.id);
    if (communityId == null) return;

    final rawMap = _controller.findRawCommunityMap(communityId);
    final initialDescription = rawMap?['description']?.toString() ?? '';
    final rawPrivate = rawMap?['is_private'];
    final initialIsPrivate = rawPrivate == true ||
        rawPrivate == 1 ||
        rawPrivate?.toString() == '1' ||
        store.isPrivate;

    final currentUserId = AuthService.currentUserId;
    final ownerId = PlayerCommunityApiMapper.parseId(
      rawMap?['owner_id'] ?? rawMap?['ownerId'],
    );
    final memberRole = (rawMap?['member_role'] ?? '').toString().toUpperCase();
    final isOwner = memberRole == 'OWNER' ||
        (currentUserId != null && ownerId != null && currentUserId == ownerId);

    final initialMembers =
        await _controller.fetchCommunityMembers(communityId);
    if (!mounted || _isDisposing) return;

    final actionResult = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => CommunityManagementScreen(
          communityId: communityId,
          initialName: store.name,
          initialDescription: initialDescription,
          initialIsPrivate: initialIsPrivate,
          isOwner: isOwner,
          currentUserId: currentUserId,
          initialMembers: initialMembers,
          onSaveDetails: (name, description, isPrivate) {
            return _controller.updateCommunity(
              communityId: communityId,
              name: name,
              description: description,
              isPrivate: isPrivate,
            );
          },
          onReloadMembers: () {
            return _controller.fetchCommunityMembers(communityId);
          },
          onRemoveMember: (memberId) {
            return _controller.removeCommunityMember(
              communityId: communityId,
              memberId: memberId,
            );
          },
          onDeleteCommunity: () {
            return _controller.deleteCommunity(communityId);
          },
          onLeaveCommunity: () {
            return _controller.leaveCommunity(communityId);
          },
        ),
      ),
    );

    if (!mounted || _isDisposing || actionResult == null) return;

    if (actionResult == 'deleted' || actionResult == 'left') {
      if (_controller.selectedStoreId == store.id) {
        _controller.selectedStoreId = null;
        _controller.activeChannelId = null;
      }
      await _refreshCommunities();
    } else if (actionResult == 'updated') {
      await _refreshCommunities(preferredStoreId: store.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final showFab =
            _controller.activeChannel == null && _controller.activeDm == null;

        return Scaffold(
          backgroundColor: AppColors.background,
          floatingActionButton: showFab
              ? FloatingActionButton.extended(
                  onPressed: _openCreateCommunityDialog,
                  backgroundColor: AppColors.primaryPurple,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add),
                  label: const Text('New community'),
                )
              : null,
          body: SafeArea(
            child: PlayerCommunityActiveView(
              stores: _controller.stores,
              dmThreads: _controller.dmThreads,
              dmContacts: _controller.dmContacts,
              selectedStore: _controller.selectedStore,
              selectedStoreId: _controller.selectedStoreId,
              activeChannel: _controller.activeChannel,
              activeChannelId: _controller.activeChannelId,
              activeDm: _controller.activeDm,
              messageController: _controller.messageController,
              onBackFromDm: _controller.closeDm,
              onSendDm: _controller.sendDmMessage,
              onBackFromChannel: _controller.closeChannel,
              onSendChannel: _controller.sendChannelMessage,
              onSelectDms: _controller.selectDms,
              onSelectStore: _controller.selectStore,
              onDiscoverStoresTap: _openJoinStoreSheet,
              onThreadTap: _controller.openDm,
              onStartNewDm: _controller.openDm,
              onChannelSelected: _controller.selectChannel,
              onOpenCommunityManagementTap: _handleOpenCommunityManagement,
            ),
          ),
        );
      },
    );
  }
}
