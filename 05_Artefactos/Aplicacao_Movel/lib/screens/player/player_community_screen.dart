import 'package:flutter/material.dart';
import '../../controllers/player/player_community_controller.dart';
import '../../controllers/shared/community_controller.dart';
import '../../models/player/player_community_api_mapper.dart';
import '../../models/player/player_community_models.dart';
import '../../theme/app_colors.dart';
import '../../widgets/player/community/community_join_store_sheet.dart';
import '../../widgets/player/community/player_community_active_view.dart';

class PlayerCommunityScreen extends StatefulWidget {
  const PlayerCommunityScreen({super.key});

  @override
  State<PlayerCommunityScreen> createState() => _PlayerCommunityScreenState();
}

class _PlayerCommunityScreenState extends State<PlayerCommunityScreen> {
  final PlayerCommunityController _controller = PlayerCommunityController();
  final CommunityController _sharedCommunityController = CommunityController();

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
    _sharedCommunityController.addListener(_onSharedControllerChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _isDisposing || _initialized) return;
      _initialized = true;
      _controller.loadInitialData();
      _sharedCommunityController.loadCommunities();
      _controller.initPolling();
    });
  }

  @override
  void dispose() {
    _isDisposing = true;
    _scaffoldMessenger = null;
    _controller.removeListener(_onControllerChanged);
    _sharedCommunityController.removeListener(_onSharedControllerChanged);
    _controller.dispose();
    _sharedCommunityController.dispose();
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

  void _onSharedControllerChanged() {
    _showErrorSnackBar(_sharedCommunityController.errorMessage);
  }

  Future<void> _refreshCommunities({String? preferredStoreId}) async {
    await _sharedCommunityController.loadCommunities();
    if (!mounted || _isDisposing) return;

    await _controller.loadInitialData();
    if (!mounted || _isDisposing) return;

    if (preferredStoreId != null && preferredStoreId.isNotEmpty) {
      _controller.selectedStoreId = preferredStoreId;
    } else if (_sharedCommunityController.selectedCommunityId != null) {
      _controller.selectedStoreId =
          _sharedCommunityController.selectedCommunityId.toString();
    }
  }

  void _openJoinStoreSheet() {
    if (!mounted || _isDisposing) return;
    showJoinStoreCommunitySheet(
      context: context,
      availableStores: _controller.availableStoresToJoin,
      onJoinStore: (store) {
        _controller.joinStore(store);
      },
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
                'Nova comunidade',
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
                        labelText: 'Nome da comunidade',
                      ),
                    ),
                    TextField(
                      controller: descCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Descrição (opcional)',
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Comunidade privada',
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
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final ok = await _sharedCommunityController.createCommunity(
                      name: nameCtrl.text,
                      description: descCtrl.text,
                      isPrivate: isPrivate,
                    );
                    if (ok && ctx.mounted) {
                      Navigator.pop(ctx, true);
                    }
                  },
                  child: const Text('Criar'),
                ),
              ],
            ),
          ),
        ) ??
        false;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      nameCtrl.dispose();
      descCtrl.dispose();
    });

    if (!created || !mounted || _isDisposing) return;

    final newId = _sharedCommunityController.selectedCommunityId?.toString();
    await _refreshCommunities(preferredStoreId: newId);
  }

  Future<void> _handleEditCommunity(PlayerStoreCommunity store) async {
    if (!mounted || _isDisposing) return;

    final communityId = PlayerCommunityApiMapper.parseId(store.id);
    if (communityId == null) return;

    Map<String, dynamic>? rawMap;
    for (final item in _sharedCommunityController.communities) {
      if (item is Map) {
        final map = Map<String, dynamic>.from(item);
        if (PlayerCommunityApiMapper.parseId(map['id']) == communityId) {
          rawMap = map;
          break;
        }
      }
    }

    final initialDescription = rawMap?['description']?.toString() ?? '';
    final rawPrivate = rawMap?['is_private'];
    final initialIsPrivate = rawPrivate == true ||
        rawPrivate == 1 ||
        rawPrivate?.toString() == '1' ||
        store.isPrivate;

    final nameCtrl = TextEditingController(text: store.name);
    final descCtrl = TextEditingController(text: initialDescription);
    bool isPrivate = initialIsPrivate;

    final updated = await showDialog<bool>(
          context: context,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setModalState) => AlertDialog(
              backgroundColor: AppColors.surface,
              title: const Text(
                'Editar comunidade',
                style: TextStyle(color: Colors.white),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Nome da comunidade',
                      ),
                    ),
                    TextField(
                      controller: descCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Descrição',
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Comunidade privada',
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
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final ok = await _sharedCommunityController.updateCommunity(
                      communityId: communityId,
                      name: nameCtrl.text,
                      description: descCtrl.text,
                      isPrivate: isPrivate,
                    );
                    if (ok && ctx.mounted) {
                      Navigator.pop(ctx, true);
                    }
                  },
                  child: const Text('Guardar'),
                ),
              ],
            ),
          ),
        ) ??
        false;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      nameCtrl.dispose();
      descCtrl.dispose();
    });

    if (!updated || !mounted || _isDisposing) return;

    await _refreshCommunities(preferredStoreId: store.id);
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
                  label: const Text('Nova comunidade'),
                )
              : null,
          body: SafeArea(
            child: PlayerCommunityActiveView(
              stores: _controller.stores,
              dmThreads: _controller.dmThreads,
              selectedStore: _controller.selectedStore,
              selectedStoreId: _controller.selectedStoreId,
              activeChannel: _controller.activeChannel,
              activeChannelId: _controller.activeChannelId,
              activeDm: _controller.activeDm,
              messageController: _controller.messageController,
              onBackFromDm: _controller.closeDm,
              onSendDm: () {
                _controller.sendDmMessage();
              },
              onBackFromChannel: _controller.closeChannel,
              onSendChannel: () {
                _controller.sendChannelMessage();
              },
              onSelectDms: _controller.selectDms,
              onSelectStore: (store) {
                _controller.selectStore(store);
              },
              onDiscoverStoresTap: _openJoinStoreSheet,
              onThreadTap: (thread) {
                _controller.openDm(thread);
              },
              onChannelSelected: (channel) {
                _controller.selectChannel(channel);
              },
              onEditCommunityTap: _handleEditCommunity,
            ),
          ),
        );
      },
    );
  }
}