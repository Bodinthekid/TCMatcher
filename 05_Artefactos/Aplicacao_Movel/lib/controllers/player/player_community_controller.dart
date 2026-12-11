import 'package:flutter/foundation.dart' show kDebugMode, debugPrint;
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
  static final bool _debugUnread = kDebugMode;

  final CommunityController _api = CommunityController();
  final TextEditingController messageController = TextEditingController();

  List<PlayerStoreCommunity> stores = [];
  List<PlayerStoreCommunity> _discoverable = [];
  List<DirectMessageThread> dmThreads = [];

  String? selectedStoreId;
  String? activeChannelId;
  String? activeDmId;

  bool _isDisposed = false;

  // ---------------------------------------------------------------------------
  // Unread / ordering state (all of it is mutated ONLY inside _syncFromApi and
  // _markStoreRead, so there is a single source of truth).
  // ---------------------------------------------------------------------------

  /// Communities with unread messages, oldest -> newest. The LAST element is
  /// the most recently active one and is rendered at index 0 of the rail.
  final List<String> _unreadStackOrder = [];

  /// Last `unread_count` returned by the server per community.
  final Map<String, int> _lastServerUnreadByStore = {};

  /// Last `last_message_at` seen per community. `containsKey` doubles as the
  /// per-store "baseline taken" flag (value may be null for empty communities).
  final Map<String, DateTime?> _lastSeenActivityByStore = {};

  /// Server unread count at the moment the user "read" the community.
  /// effectiveUnread = serverUnread - baseline. This hides stale server counts
  /// (server not yet updated / stale list) without hiding genuinely new messages.
  final Map<String, int> _readBaselineByStore = {};

  /// Auto-select the first community only once, so DMs can stay selected.
  bool _didAutoSelectInitialStore = false;

  String _lastDebugSignature = '';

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

  // ---------------------------------------------------------------------------
  // Parsing helpers
  // ---------------------------------------------------------------------------

  int _parseIntValue(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  DateTime? _parseDate(dynamic raw) {
    if (raw == null) return null;
    final s = raw.toString().trim();
    if (s.isEmpty) return null;
    return DateTime.tryParse(s);
  }

  DateTime _activityOf(String id) =>
      _lastSeenActivityByStore[id] ?? DateTime.fromMillisecondsSinceEpoch(0);

  // ---------------------------------------------------------------------------
  // Unread logic
  // ---------------------------------------------------------------------------

  /// Marks a community as read using the last server count we know about.
  /// Called ONLY on explicit user actions (tap community / open channel / join),
  /// never for the community that was merely auto-selected.
  void _markStoreRead(String storeId) {
    if (storeId.isEmpty) return;
    _readBaselineByStore[storeId] = _lastServerUnreadByStore[storeId] ?? 0;
  }

  /// Computes the effective unread count for one community and records the
  /// baselines. Communities that must jump to the top are added to [bumped].
  int _resolveUnread(String id, Map<String, dynamic> m, List<String> bumped) {
    final serverUnread = _parseIntValue(m['unread_count'] ?? m['unreadCount']);
    final activityAt = _parseDate(m['last_message_at'] ?? m['lastMessageAt']);

    final hasBaseline = _lastSeenActivityByStore.containsKey(id);
    final prevActivity = _lastSeenActivityByStore[id];
    final prevServerUnread = _lastServerUnreadByStore[id] ?? 0;

    // "New activity" must be strictly newer than what we've seen, so a stale
    // list can never look like fresh activity. The first sync of a community
    // only records the baseline (no bump).
    final activityAdvanced = hasBaseline &&
        activityAt != null &&
        (prevActivity == null || activityAt.isAfter(prevActivity));
    // Covers two messages inside the same second (timestamp doesn't change).
    final serverUnreadIncreased = hasBaseline && serverUnread > prevServerUnread;

    if (!hasBaseline || activityAdvanced) {
      _lastSeenActivityByStore[id] = activityAt;
    }
    _lastServerUnreadByStore[id] = serverUnread;

    // Explicitly viewing = a channel of this community is open. A community that
    // is only selected by default (no channel open) keeps its unread state.
    final isExplicitlyViewing = selectedStoreId == id && activeChannelId != null;
    if (isExplicitlyViewing) {
      // The chat poll is marking messages as read on the server; keep the
      // baseline glued to the server count so stale lists can't revive it.
      _readBaselineByStore[id] = serverUnread;
      return 0;
    }

    var baseline = _readBaselineByStore[id];
    if (baseline != null && serverUnread < baseline) {
      // Server caught up (channels were really marked read): follow it down.
      baseline = serverUnread;
      _readBaselineByStore[id] = baseline;
    }

    final effective = serverUnread > (baseline ?? 0)
        ? serverUnread - (baseline ?? 0)
        : 0;

    if (effective > 0 && (activityAdvanced || serverUnreadIncreased)) {
      bumped.add(id);
    }
    return effective;
  }

  /// Moves bumped communities to the top of the stack (oldest activity first,
  /// so the most recent one ends up last = index 0 on the rail).
  void _applyBumps(List<String> bumped) {
    if (bumped.isEmpty) return;
    bumped.sort((a, b) => _activityOf(a).compareTo(_activityOf(b)));
    for (final id in bumped) {
      _unreadStackOrder.remove(id);
      _unreadStackOrder.add(id);
    }
  }

  /// Drops every trace of communities that are no longer joined.
  void _forgetMissingStores(Set<String> presentIds) {
    _unreadStackOrder.removeWhere((id) => !presentIds.contains(id));
    _lastServerUnreadByStore.removeWhere((id, _) => !presentIds.contains(id));
    _lastSeenActivityByStore.removeWhere((id, _) => !presentIds.contains(id));
    _readBaselineByStore.removeWhere((id, _) => !presentIds.contains(id));
  }

  /// Pure ordering step: unread communities first (LIFO), then the rest in
  /// server order. Does not touch unread counts.
  List<PlayerStoreCommunity> _orderByUnreadStack(
    List<PlayerStoreCommunity> built,
  ) {
    final byId = <String, PlayerStoreCommunity>{
      for (final s in built) s.id: s,
    };

    // Remove communities that were read (or disappeared).
    _unreadStackOrder.removeWhere((id) => (byId[id]?.unreadCount ?? 0) == 0);

    // Communities that are unread but were never bumped (e.g. unread already
    // present at app start): insert oldest -> newest by last activity.
    final missing = built
        .where((s) => s.unreadCount > 0 && !_unreadStackOrder.contains(s.id))
        .map((s) => s.id)
        .toList()
      ..sort((a, b) => _activityOf(a).compareTo(_activityOf(b)));
    _unreadStackOrder.addAll(missing);

    final ordered = <PlayerStoreCommunity>[];
    final placed = <String>{};

    // Latest in the stack first -> index 0.
    for (final id in _unreadStackOrder.reversed) {
      final item = byId[id];
      if (item != null && placed.add(id)) ordered.add(item);
    }
    // Everything else keeps the order received from the server.
    for (final item in built) {
      if (placed.add(item.id)) ordered.add(item);
    }
    return ordered;
  }

  void _logUnreadState() {
    if (!_debugUnread) return;
    final signature = '${stores.map((s) => '${s.name}(${s.unreadCount})').join(' | ')}'
        '  stack(top->bottom)=${_unreadStackOrder.reversed.join(',')}'
        '  selected=$selectedStoreId channel=$activeChannelId';
    if (signature == _lastDebugSignature) return; // only log on change
    _lastDebugSignature = signature;
    debugPrint('[unread] $signature');
  }

  // ---------------------------------------------------------------------------
  // Polling
  // ---------------------------------------------------------------------------

  /// Starts 5s polling for communities (and the channel list when no chat is open).
  /// NOTE: the _api listener already triggers _syncFromApi, so no manual
  /// _forwardNotify() here (it caused a duplicate sync per tick).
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
            // loadMessages:false -> refreshing the channel LIST must not mark
            // the first channel as read on the backend.
            await _api.loadChannels(communityId, loadMessages: false);
          }
        }
      },
      autoStart: true,
    );
  }

  /// Starts 2s polling for the active chat (channel or DM).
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

  void _stopActiveChatPolling() {
    AppPollingManager.instance.removeChatCallback(_chatPollKey);
  }

  // ---------------------------------------------------------------------------
  // Backend -> UI models
  // ---------------------------------------------------------------------------

  void _syncFromApi() {
    final allMaps = _api.communities
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();

    final currentSelectedId =
        selectedStoreId ?? _api.selectedCommunityId?.toString();
    // Only an explicitly opened channel counts, so #general never auto-opens.
    final currentChannelId = activeChannelId;

    final mappedChannels = _api.channels.whereType<Map>().map((raw) {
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
            .whereType<Map>()
            .map((raw) => PlayerCommunityApiMapper.toCommunityMessage(
                  Map<String, dynamic>.from(raw),
                  channelId: currentChannelId,
                ))
            .toList();

    final joinedMaps = allMaps.where(PlayerCommunityApiMapper.isMember).toList();
    final discoverableMaps =
        allMaps.where((m) => !PlayerCommunityApiMapper.isMember(m)).toList();

    // 1) Build models with the effective unread count.
    final bumped = <String>[];
    final builtStores = <PlayerStoreCommunity>[];
    for (final m in joinedMaps) {
      final idStr = (m['id'] ?? '').toString();
      final isCurrent = idStr == currentSelectedId;
      final unread = _resolveUnread(idStr, m, bumped);
      final name = (m['name'] ?? m['store_name'] ?? 'Community').toString();

      builtStores.add(PlayerStoreCommunity(
        id: idStr,
        name: name,
        initials: PlayerCommunityApiMapper.buildInitials(name),
        iconUrl: m['icon_url']?.toString() ?? m['avatar_url']?.toString(),
        accentColor: PlayerCommunityApiMapper.colorFromKey(
          idStr.isEmpty ? name : idStr,
        ),
        onlineCount: _parseIntValue(m['online_count']),
        memberCount: _parseIntValue(m['member_count']),
        unreadCount: unread,
        isPrivate: m['is_private'] == true ||
            m['is_private'] == 1 ||
            m['isPrivate'] == true,
        hasPendingJoinRequest: m['has_pending_request'] == true ||
            m['hasPendingRequest'] == true ||
            (m['join_request_status']?.toString().toUpperCase() == 'PENDING'),
        channels: isCurrent ? mappedChannels : const [],
        members: const [],
        messages: isCurrent ? mappedMessages : const [],
      ));
    }

    // 2) Update the stack and order the rail.
    _applyBumps(bumped);
    _forgetMissingStores(builtStores.map((s) => s.id).toSet());
    stores = _orderByUnreadStack(builtStores);

    _discoverable = discoverableMaps
        .map((m) => PlayerCommunityApiMapper.toPlayerStoreCommunity(m))
        .toList();

    // 3) Selection. Auto-select only ONCE so selectDms() is not overridden.
    if (selectedStoreId == null) {
      if (!_didAutoSelectInitialStore && stores.isNotEmpty) {
        selectedStoreId = stores.first.id;
        _didAutoSelectInitialStore = true;
      }
    } else if (!stores.any((s) => s.id == selectedStoreId)) {
      selectedStoreId = stores.isNotEmpty ? stores.first.id : null;
      activeChannelId = null;
    }

    // 4) Active DM thread.
    if (activeDmId != null) {
      final parsedDms = _api.directMessages
          .whereType<Map>()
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

    _logUnreadState();
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  Future<void> loadInitialData({bool joinedOnly = false}) async {
    await _api.loadCommunities(joinedOnly: joinedOnly);
    final communityId = PlayerCommunityApiMapper.parseId(
      selectedStoreId ?? _api.selectedCommunityId,
    );
    if (communityId != null) {
      // Must NOT fetch messages: that would mark the default community's first
      // channel as read although the user never opened it.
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
      _markStoreRead(store.id);
      await _api.loadChannels(communityId, loadMessages: false);
      if (!_isDisposed) notifyListeners();
    }
  }

  void selectDms() {
    _stopActiveChatPolling();
    selectedStoreId = null;
    activeChannelId = null;
    _didAutoSelectInitialStore = true; // never override an explicit DMs choice
    notifyListeners();
  }

  Future<void> selectStore(PlayerStoreCommunity store) async {
    _stopActiveChatPolling();
    selectedStoreId = store.id;
    activeChannelId = null;
    activeDmId = null;
    _didAutoSelectInitialStore = true;

    // Explicit open -> mark read. The baseline keeps stale server counts hidden.
    _markStoreRead(store.id);

    // Drop data that belongs to the previously selected community so it is not
    // attached to this one until the new channel list arrives.
    _api.channels = [];
    _api.channelMessages = [];

    _syncFromApi(); // re-derive unread + order from the single source of truth
    notifyListeners();

    final communityId = PlayerCommunityApiMapper.parseId(store.id);
    if (communityId != null) {
      // Only the channel LIST: opening a community must not mark a channel read.
      await _api.loadChannels(communityId, loadMessages: false);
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

    if (selectedStoreId != null) {
      _markStoreRead(selectedStoreId!);
    }

    // Avoid showing the previous channel's messages under the new channel.
    _api.channelMessages = [];

    _syncFromApi();
    notifyListeners();

    _startActiveChatPolling();

    final communityId = PlayerCommunityApiMapper.parseId(selectedStoreId);
    final channelId = PlayerCommunityApiMapper.parseId(channel.id);
    if (communityId != null && channelId != null) {
      // This fetch is what marks the channel as read on the backend.
      await _api.loadChannelMessages(
        communityId: communityId,
        channelId: channelId,
      );
    }
  }

  void closeChannel() {
    _stopActiveChatPolling();
    activeChannelId = null;
    // The read baseline set while viewing keeps stale server counts from
    // reviving the badge until the next fresh communities fetch.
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