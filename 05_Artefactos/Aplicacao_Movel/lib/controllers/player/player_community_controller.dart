import 'package:flutter/material.dart';
import '../../models/player/player_community_api_mapper.dart';
import '../../models/player/player_community_models.dart';
import '../../models/store/store_community_models.dart';
import '../../services/shared/app_polling_manager.dart';
import '../../services/shared/auth_services.dart';
import '../../utils/community_time_formatter.dart';
import '../../widgets/player/profile/profile_header_card.dart';
import '../shared/community_controller.dart';

class PlayerCommunityController extends ChangeNotifier {
  static const String _communitiesPollKey = 'player_community_5s';
  static const String _chatPollKey = 'player_chat_2s';

  final CommunityController _api = CommunityController();
  final TextEditingController messageController = TextEditingController();

  List<PlayerStoreCommunity> stores = [];
  List<PlayerStoreCommunity> _discoverable = [];
  List<DirectMessageThread> dmThreads = [];

  String? selectedStoreId;
  String? activeChannelId;
  String? activeDmId;

  bool _isDisposed = false;

  bool get isLoading => _api.isLoading;
  bool get isSubmitting => _api.isSubmitting;
  String? get errorMessage => _api.errorMessage;

  String get _userName => AuthService.currentUserName ?? 'You';

  PlayerStoreCommunity? get selectedStore =>
      stores.where((s) => s.id == selectedStoreId).firstOrNull;

  CommunityChannel? get activeChannel =>
      selectedStore?.channels.where((c) => c.id == activeChannelId).firstOrNull;

  DirectMessageThread? get activeDm =>
      dmThreads.where((t) => t.id == activeDmId).firstOrNull;

  List<PlayerStoreCommunity> get availableStoresToJoin {
    final joinedIds = stores.map((s) => s.id).toSet();
    return _discoverable.where((s) => !joinedIds.contains(s.id)).toList();
  }

  PlayerCommunityController() {
    _api.addListener(_forwardNotify);
  }

  void _forwardNotify() {
    if (_isDisposed) return;
    _syncFromApi();
    notifyListeners();
  }

  void initPolling() {
    AppPollingManager.instance.setCommunitiesCallback(
      _communitiesPollKey,
      () async {
        if (_isDisposed) return;
        await _api.loadCommunities();
        if (_isDisposed) return;

        if (selectedStoreId != null &&
            activeChannelId == null &&
            activeDmId == null) {
          final communityId = PlayerCommunityApiMapper.parseId(selectedStoreId);
          if (communityId != null) {
            await _api.loadChannels(communityId);
          }
        }
        _forwardNotify();
      },
      autoStart: true,
    );
  }

  void _startActiveChatPolling() {
    AppPollingManager.instance.setChatCallback(
      _chatPollKey,
      () async {
        if (_isDisposed) return;
        final communityId = PlayerCommunityApiMapper.parseId(selectedStoreId);
        final channelId = PlayerCommunityApiMapper.parseId(activeChannelId);
        final dmUserId = PlayerCommunityApiMapper.parseId(activeDmId);

        if (channelId != null && communityId != null) {
          await _api.loadChannelMessages(
            communityId: communityId,
            channelId: channelId,
          );
        } else if (dmUserId != null) {
          await _api.loadDirectMessages(dmUserId);
        }
        _forwardNotify();
      },
      autoStart: true,
    );
  }

  void _stopActiveChatPolling() {
    AppPollingManager.instance.removeChatCallback(_chatPollKey);
  }

  void _syncFromApi() {
    final allMaps = _api.communities
        .whereType()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();

    final currentSelectedId =
        selectedStoreId ?? _api.selectedCommunityId?.toString();
    final currentChannelId =
        activeChannelId ?? _api.selectedChannelId?.toString();

    final mappedChannels = _api.channels.whereType().map((raw) {
      final ch = Map<String, dynamic>.from(raw);
      return CommunityChannel(
        id: (ch['id'] ?? '').toString(),
        name: (ch['name'] ?? 'general').toString(),
        topic: (ch['topic'] ?? ch['description'] ?? '').toString(),
        category: (ch['category'] ?? 'General').toString(),
        isAnnouncement:
            ch['isAnnouncement'] == true || ch['is_announcement'] == true,
        unreadCount: 0,
      );
    }).toList();

    final mappedMessages = currentChannelId == null
        ? <CommunityMessage>[]
        : _api.channelMessages
            .whereType()
            .map((raw) => PlayerCommunityApiMapper.toCommunityMessage(
                  Map<String, dynamic>.from(raw),
                  channelId: currentChannelId,
                ))
            .toList();

    final joinedMaps = allMaps.where(PlayerCommunityApiMapper.isMember).toList();
    final discoverableMaps =
        allMaps.where((m) => !PlayerCommunityApiMapper.isMember(m)).toList();

    stores = joinedMaps.map((m) {
      final idStr = (m['id'] ?? '').toString();
      final isCurrent = idStr == currentSelectedId;
      return PlayerCommunityApiMapper.toPlayerStoreCommunity(
        m,
        channels: isCurrent ? mappedChannels : const [],
        messages: isCurrent ? mappedMessages : const [],
      );
    }).toList();

    _discoverable = discoverableMaps
        .map((m) => PlayerCommunityApiMapper.toPlayerStoreCommunity(m))
        .toList();

    if (selectedStoreId == null && stores.isNotEmpty) {
      selectedStoreId = stores.first.id;
    } else if (selectedStoreId != null &&
        !stores.any((s) => s.id == selectedStoreId)) {
      selectedStoreId = stores.isNotEmpty ? stores.first.id : null;
    }

    if (activeDmId != null) {
      final parsedDms = _api.directMessages
          .whereType()
          .map((m) => PlayerCommunityApiMapper.toDirectMessageItem(
                Map<String, dynamic>.from(m),
              ))
          .toList();

      dmThreads = dmThreads.map((t) {
        if (t.id == activeDmId) {
          return DirectMessageThread(
            id: t.id,
            playerName: t.playerName,
            username: t.username,
            avatarUrl: t.avatarUrl,
            statusColor: t.statusColor,
            statusLabel: t.statusLabel,
            favoriteGame: t.favoriteGame,
            lastTime:
                parsedDms.isNotEmpty ? parsedDms.last.timestamp : t.lastTime,
            unreadCount: 0,
            messages: parsedDms,
          );
        }
        return t;
      }).toList();
    }
  }

  Future<void> loadInitialData({bool joinedOnly = false}) async {
    await _api.loadCommunities(joinedOnly: joinedOnly);
    final communityId = PlayerCommunityApiMapper.parseId(
      selectedStoreId ?? _api.selectedCommunityId,
    );
    if (communityId != null) {
      await _api.loadChannels(communityId);
      if (_api.selectedChannelId != null) {
        activeChannelId = _api.selectedChannelId.toString();
      }
    }
  }

  Future<bool> createPlayerCommunity({
    required String name,
    String description = '',
    bool isPrivate = false,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return false;

    final created = await _api.createCommunity(
      name: trimmedName,
      description: description.trim(),
      isPrivate: isPrivate,
    );
    if (!created || _isDisposed) return false;

    final newId = _api.selectedCommunityId?.toString();
    if (newId != null && newId.isNotEmpty) {
      selectedStoreId = newId;
    }
    activeChannelId = null;
    activeDmId = null;

    final communityId = PlayerCommunityApiMapper.parseId(selectedStoreId);
    if (communityId != null) {
      await _api.loadChannels(communityId);
    }

    if (!_isDisposed) {
      _forwardNotify();
    }
    return true;
  }

  Future<void> joinStore(PlayerStoreCommunity store) async {
    final communityId = PlayerCommunityApiMapper.parseId(store.id);
    if (communityId == null) return;

    final ok = await _api.joinCommunity(communityId);
    if (ok && !_isDisposed) {
      selectedStoreId = store.id;
      activeChannelId = _api.selectedChannelId?.toString();
      activeDmId = null;
      notifyListeners();
    }
  }

  void selectDms() {
    _stopActiveChatPolling();
    selectedStoreId = null;
    activeChannelId = null;
    notifyListeners();
  }

  Future<void> selectStore(PlayerStoreCommunity store) async {
    _stopActiveChatPolling();
    selectedStoreId = store.id;
    activeChannelId = null;
    activeDmId = null;
    notifyListeners();

    final communityId = PlayerCommunityApiMapper.parseId(store.id);
    if (communityId != null) {
      await _api.loadChannels(communityId);
      activeChannelId = _api.selectedChannelId?.toString();
      if (!_isDisposed) notifyListeners();
    }
  }

  Future<void> openDm(DirectMessageThread thread) async {
    activeChannelId = null;
    activeDmId = thread.id;
    if (!dmThreads.any((t) => t.id == thread.id)) {
      dmThreads = [...dmThreads, thread];
    }
    notifyListeners();

    _startActiveChatPolling();

    final otherUserId = PlayerCommunityApiMapper.parseId(thread.id);
    if (otherUserId != null) {
      await _api.loadDirectMessages(otherUserId);
    }
  }

  void closeDm() {
    _stopActiveChatPolling();
    activeDmId = null;
    notifyListeners();
  }

  Future<void> selectChannel(CommunityChannel channel) async {
    activeDmId = null;
    activeChannelId = channel.id;
    notifyListeners();

    _startActiveChatPolling();

    final communityId = PlayerCommunityApiMapper.parseId(selectedStoreId);
    final channelId = PlayerCommunityApiMapper.parseId(channel.id);
    if (communityId != null && channelId != null) {
      await _api.loadChannelMessages(
        communityId: communityId,
        channelId: channelId,
      );
    }
  }

  void closeChannel() {
    _stopActiveChatPolling();
    activeChannelId = null;
    notifyListeners();
  }

  Future<void> sendChannelMessage() async {
    final text = messageController.text.trim();
    final communityId = PlayerCommunityApiMapper.parseId(selectedStoreId);
    final channelId = PlayerCommunityApiMapper.parseId(activeChannelId);
    if (text.isEmpty || communityId == null || channelId == null) return;

    final ok = await _api.sendChannelMessage(
      communityId: communityId,
      channelId: channelId,
      content: text,
    );
    if (ok && !_isDisposed) {
      messageController.clear();
    }
  }

  Future<void> sendDmMessage() async {
    final text = messageController.text.trim();
    final otherUserId = PlayerCommunityApiMapper.parseId(activeDmId);
    if (text.isEmpty || otherUserId == null) return;

    final ok = await _api.sendDirectMessage(
      otherUserId: otherUserId,
      content: text,
    );
    if (ok && !_isDisposed) {
      messageController.clear();
      if (activeDm != null &&
          !activeDm!.messages.any((m) => m.text == text && m.isMe)) {
        final fallbackItem = DirectMessageItem(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          senderName: _userName,
          senderAvatar: ProfileHeaderCard.savedAvatar,
          timestamp: formatCommunityNow(),
          dateGroup: 'Today',
          text: text,
          isMe: true,
        );
        dmThreads = dmThreads.map((t) {
          if (t.id == activeDmId) {
            return DirectMessageThread(
              id: t.id,
              playerName: t.playerName,
              username: t.username,
              avatarUrl: t.avatarUrl,
              statusColor: t.statusColor,
              statusLabel: t.statusLabel,
              favoriteGame: t.favoriteGame,
              lastTime: fallbackItem.timestamp,
              unreadCount: 0,
              messages: [...t.messages, fallbackItem],
            );
          }
          return t;
        }).toList();
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _stopActiveChatPolling();
    AppPollingManager.instance.removeCommunitiesCallback(_communitiesPollKey);
    _api.removeListener(_forwardNotify);
    _api.dispose();
    messageController.dispose();
    super.dispose();
  }
}