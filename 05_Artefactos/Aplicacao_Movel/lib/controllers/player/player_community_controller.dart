// Estado da aba Community do jogador: comunidades a que pertence, canais, mensagens,
// DMs e não lidas. Usa o CommunityController (API /api/communities e /api/messages)
// e o AppPollingManager para atualizar as conversas de poucos em poucos segundos.
import 'dart:async' show unawaited;
import 'package:flutter/material.dart';
import '../../models/player/player_community_api_mapper.dart';
import '../../models/player/player_community_models.dart';
import '../../models/store/store_community_models.dart';
import '../../services/shared/app_polling_manager.dart';
import '../../services/shared/auth_services.dart';
import '../../utils/community/community_unread_stack_tracker.dart';
import '../../utils/community/dm_stack_tracker.dart';
import '../../utils/community/player_dm_sync_helper.dart';
import '../../utils/community_time_formatter.dart';
import '../../widgets/player/profile/profile_header_card.dart';
import '../shared/community_controller.dart';

class PlayerCommunityController extends ChangeNotifier {
  static const String _communitiesPollKey = 'player_community_5s';
  static const String _chatPollKey = 'player_chat_2s';

  final CommunityController _api = CommunityController();
  final TextEditingController messageController = TextEditingController();
  final DmStackTracker _dmStack = DmStackTracker();
  final CommunityUnreadStackTracker _unreadTracker =
      CommunityUnreadStackTracker();

  List<PlayerStoreCommunity> stores = [];
  List<PlayerStoreCommunity> _discoverable = [];
  List<DirectMessageThread> dmThreads = [];
  List<Map<String, dynamic>> dmContacts = [];

  String? selectedStoreId;
  String? activeChannelId;
  String? activeDmId;

  bool _isDisposed = false;
  bool _didAutoSelectInitialStore = false;

  bool get isLoading => _api.isLoading;
  bool get isSubmitting => _api.isSubmitting;
  String? get errorMessage => _api.errorMessage;
  int? get lastSelectedCommunityId => _api.selectedCommunityId;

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

  int _toInt(dynamic raw) =>
      raw is int ? raw : (raw is num ? raw.toInt() : int.tryParse('$raw') ?? 0);

  DateTime? _toDate(dynamic raw) =>
      raw == null || raw.toString().trim().isEmpty
          ? null
          : DateTime.tryParse(raw.toString().trim());

  Map<String, dynamic>? findRawCommunityMap(int communityId) {
    for (final item in _api.communities) {
      if (item is Map) {
        final map = Map<String, dynamic>.from(item);
        if (PlayerCommunityApiMapper.parseId(map['id']) == communityId) {
          return map;
        }
      }
    }
    return null;
  }

  Future<bool> createCommunity({
    required String name,
    String? description,
    int? gameId,
    bool isPrivate = false,
  }) =>
      _api.createCommunity(
        name: name,
        description: description,
        gameId: gameId,
        isPrivate: isPrivate,
      );

  Future<bool> updateCommunity({
    required int communityId,
    required String name,
    String? description,
    int? gameId,
    bool isPrivate = false,
  }) =>
      _api.updateCommunity(
        communityId: communityId,
        name: name,
        description: description,
        gameId: gameId,
        isPrivate: isPrivate,
      );

  Future<List<dynamic>> fetchCommunityMembers(int communityId) =>
      _api.fetchCommunityMembers(communityId);

  Future<bool> removeCommunityMember({
    required int communityId,
    required int memberId,
  }) =>
      _api.removeCommunityMember(communityId: communityId, memberId: memberId);

  Future<bool> deleteCommunity(int communityId) =>
      _api.deleteCommunity(communityId);

  Future<bool> leaveCommunity(int communityId) =>
      _api.leaveCommunity(communityId);

  void initPolling() {
    AppPollingManager.instance.setCommunitiesCallback(
      _communitiesPollKey,
      () async {
        if (_isDisposed) return;

        await Future.wait([
          _api.loadCommunities(),
          _refreshDmThreadsAndContacts(),
        ]);
        if (_isDisposed) return;

        final communityId = PlayerCommunityApiMapper.parseId(selectedStoreId);
        if (communityId != null &&
            activeChannelId == null &&
            activeDmId == null) {
          await _api.loadChannels(communityId, loadMessages: false);
        }
      },
      autoStart: true,
    );
  }

  Future<void> _refreshDmThreadsAndContacts() async {
    await Future.wait([
      _api.loadDmThreads(),
      _api.loadDmContacts(),
    ]);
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
      },
      autoStart: true,
    );
  }

  void _stopActiveChatPolling() =>
      AppPollingManager.instance.removeChatCallback(_chatPollKey);

  void _syncFromApi() {
    final allMaps = _api.communities
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();

    final currentSelectedId =
        selectedStoreId ?? _api.selectedCommunityId?.toString();
    final currentChannelId = activeChannelId;

    final mappedChannels = _api.channels.whereType<Map>().map((raw) {
      final ch = Map<String, dynamic>.from(raw);
      return CommunityChannel(
        id: '${ch['id'] ?? ''}',
        name: '${ch['name'] ?? 'general'}',
        topic: '${ch['topic'] ?? ch['description'] ?? ''}',
        category: '${ch['category'] ?? 'General'}',
        isAnnouncement:
            ch['isAnnouncement'] == true || ch['is_announcement'] == true,
        unreadCount: 0,
      );
    }).toList();

    final mappedMessages = currentChannelId == null
        ? const <CommunityMessage>[]
        : _api.channelMessages
            .whereType<Map>()
            .map((raw) => PlayerCommunityApiMapper.toCommunityMessage(
                  Map<String, dynamic>.from(raw),
                  channelId: currentChannelId,
                ))
            .toList();

    final bumped = <String>[];
    final builtStores = <PlayerStoreCommunity>[];
    for (final m in allMaps.where(PlayerCommunityApiMapper.isMember)) {
      final idStr = '${m['id'] ?? ''}';
      final name = '${m['name'] ?? m['store_name'] ?? 'Community'}';
      final isCurrent = idStr == currentSelectedId;

      builtStores.add(PlayerStoreCommunity(
        id: idStr,
        name: name,
        initials: PlayerCommunityApiMapper.buildInitials(name),
        iconUrl: m['icon_url']?.toString() ?? m['avatar_url']?.toString(),
        accentColor: PlayerCommunityApiMapper.colorFromKey(
          idStr.isEmpty ? name : idStr,
        ),
        onlineCount: _toInt(m['online_count']),
        memberCount: _toInt(m['member_count']),
        unreadCount: _unreadTracker.resolveUnread(
          id: idStr,
          serverUnread: _toInt(m['unread_count'] ?? m['unreadCount']),
          activityAt: _toDate(m['last_message_at'] ?? m['lastMessageAt']),
          isViewingStoreChannel:
              selectedStoreId == idStr && activeChannelId != null,
          bumped: bumped,
        ),
        isPrivate: m['is_private'] == true ||
            m['is_private'] == 1 ||
            m['isPrivate'] == true,
        hasPendingJoinRequest: m['has_pending_request'] == true ||
            m['hasPendingRequest'] == true ||
            '${m['join_request_status'] ?? ''}'.toUpperCase() == 'PENDING',
        isVerified: PlayerCommunityApiMapper.isVerifiedCommunity(m),
        channels: isCurrent ? mappedChannels : const [],
        members: const [],
        messages: isCurrent ? mappedMessages : const [],
      ));
    }

    stores = _unreadTracker.orderStores(
      built: builtStores,
      bumped: bumped,
      selectedStoreId: selectedStoreId,
      activeChannelId: activeChannelId,
    );

    _discoverable = allMaps
        .where((m) => !PlayerCommunityApiMapper.isMember(m))
        .map((m) => PlayerCommunityApiMapper.toPlayerStoreCommunity(m))
        .toList();

    if (selectedStoreId == null) {
      if (!_didAutoSelectInitialStore && stores.isNotEmpty) {
        selectedStoreId = stores.first.id;
        _didAutoSelectInitialStore = true;
      }
    } else if (!stores.any((s) => s.id == selectedStoreId)) {
      selectedStoreId = stores.isNotEmpty ? stores.first.id : null;
      activeChannelId = null;
    }

    dmContacts = PlayerDmSyncHelper.parseContacts(_api.dmContacts);
    dmThreads = PlayerDmSyncHelper.syncThreads(
      rawThreads: _api.dmThreads,
      rawActiveMessages: _api.directMessages,
      currentThreads: dmThreads,
      activeDmId: activeDmId,
      dmStack: _dmStack,
      toInt: _toInt,
      toDate: _toDate,
    );
  }

  Future<void> loadInitialData({bool joinedOnly = false}) async {
    await Future.wait([
      _api.loadCommunities(joinedOnly: joinedOnly),
      _refreshDmThreadsAndContacts(),
    ]);
    if (_isDisposed) return;
    final communityId = PlayerCommunityApiMapper.parseId(
      selectedStoreId ?? _api.selectedCommunityId,
    );
    if (communityId != null) {
      await _api.loadChannels(communityId, loadMessages: false);
    }
  }

  Future<void> joinStore(PlayerStoreCommunity store) async {
    final communityId = PlayerCommunityApiMapper.parseId(store.id);
    if (communityId == null) return;

    final ok = await _api.joinCommunity(communityId);
    if (ok && !_isDisposed) {
      selectedStoreId = store.id;
      activeChannelId = null;
      activeDmId = null;
      _didAutoSelectInitialStore = true;
      _unreadTracker.markRead(store.id);
      await _api.loadChannels(communityId, loadMessages: false);
      if (!_isDisposed) notifyListeners();
    }
  }

  void selectDms() {
    _stopActiveChatPolling();
    selectedStoreId = null;
    activeChannelId = null;
    _didAutoSelectInitialStore = true;
    unawaited(_refreshDmThreadsAndContacts());
    notifyListeners();
  }

  Future<void> selectStore(PlayerStoreCommunity store) async {
    _stopActiveChatPolling();
    selectedStoreId = store.id;
    activeChannelId = null;
    activeDmId = null;
    _didAutoSelectInitialStore = true;

    _unreadTracker.markRead(store.id);
    _api.channels = [];
    _api.channelMessages = [];
    _syncFromApi();
    notifyListeners();

    final communityId = PlayerCommunityApiMapper.parseId(store.id);
    if (communityId != null) {
      await _api.loadChannels(communityId, loadMessages: false);
      if (!_isDisposed) notifyListeners();
    }
  }

  Future<void> openDm(DirectMessageThread thread) async {
    activeChannelId = null;
    activeDmId = thread.id;

    final exists = dmThreads.any((t) => t.id == thread.id);
    if (!exists) _dmStack.bump(thread.id, activityAt: DateTime.now());

    final list = exists
        ? dmThreads
            .map((t) => t.id == thread.id
                ? PlayerDmSyncHelper.copyThread(t, unreadCount: 0)
                : t)
            .toList()
        : [...dmThreads, thread];
    dmThreads = _dmStack.orderLifo(list);
    notifyListeners();

    _startActiveChatPolling();
    final otherUserId = PlayerCommunityApiMapper.parseId(thread.id);
    if (otherUserId != null) await _api.loadDirectMessages(otherUserId);
  }

  void closeDm() {
    _stopActiveChatPolling();
    activeDmId = null;
    notifyListeners();
  }

  Future<void> selectChannel(CommunityChannel channel) async {
    activeDmId = null;
    activeChannelId = channel.id;

    if (selectedStoreId != null) _unreadTracker.markRead(selectedStoreId!);
    _api.channelMessages = [];
    _syncFromApi();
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
    if (ok && !_isDisposed) messageController.clear();
  }

  Future<void> sendDmMessage() async {
    final text = messageController.text.trim();
    final otherUserId = PlayerCommunityApiMapper.parseId(activeDmId);
    if (text.isEmpty || otherUserId == null) return;

    final ok = await _api.sendDirectMessage(
      otherUserId: otherUserId,
      content: text,
    );
    if (!ok || _isDisposed) return;

    messageController.clear();
    _dmStack.bump(activeDmId!, activityAt: DateTime.now());

    final current = activeDm;
    if (current != null &&
        !current.messages.any((m) => m.text == text && m.isMe)) {
      final item = DirectMessageItem(
        id: '${DateTime.now().millisecondsSinceEpoch}',
        senderName: _userName,
        senderAvatar: ProfileHeaderCard.savedAvatar,
        timestamp: formatCommunityNow(),
        dateGroup: 'Today',
        text: text,
        isMe: true,
      );
      dmThreads = _dmStack.orderLifo(
        dmThreads
            .map((t) => t.id == activeDmId
                ? PlayerDmSyncHelper.copyThread(
                    t,
                    lastTime: item.timestamp,
                    unreadCount: 0,
                    messages: [...t.messages, item],
                  )
                : t)
            .toList(),
      );
      notifyListeners();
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
