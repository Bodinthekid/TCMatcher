import 'package:flutter/material.dart';
import '../../data/player/discoverable_stores_mock.dart';
import '../../data/player/player_community_dms_mock.dart';
import '../../data/player/player_community_stores_mock.dart';
import '../../models/player/player_community_models.dart';
import '../../models/store/store_community_models.dart';
import '../../services/shared/auth_services.dart';
import '../../utils/community_time_formatter.dart';
import '../../widgets/player/profile/profile_header_card.dart';

class PlayerCommunityController extends ChangeNotifier {
  final TextEditingController messageController = TextEditingController();
  final List<PlayerStoreCommunity> stores = PlayerCommunityStoresMock.buildJoinedStores();
  final List<PlayerStoreCommunity> _discoverable = DiscoverableStoresMock.buildDiscoverableStores();
  final List<DirectMessageThread> dmThreads = PlayerCommunityDmsMock.buildDmThreads();

  String? selectedStoreId;
  String? activeChannelId;
  String? activeDmId;

  String get _userName => AuthService.currentUserName ?? 'You';
  PlayerStoreCommunity? get selectedStore => stores.where((s) => s.id == selectedStoreId).firstOrNull;
  CommunityChannel? get activeChannel =>
      selectedStore?.channels.where((c) => c.id == activeChannelId).firstOrNull;
  DirectMessageThread? get activeDm => dmThreads.where((t) => t.id == activeDmId).firstOrNull;

  List<PlayerStoreCommunity> get availableStoresToJoin {
    final joinedIds = stores.map((s) => s.id).toSet();
    return _discoverable.where((s) => !joinedIds.contains(s.id)).toList();
  }

  void _update(VoidCallback fn) {
    fn();
    notifyListeners();
  }

  void joinStore(PlayerStoreCommunity store) => _update(() {
        stores.add(store);
        selectedStoreId = store.id;
        activeChannelId = null;
        activeDmId = null;
      });

  void selectDms() => _update(() {
        selectedStoreId = null;
        activeChannelId = null;
      });

  void selectStore(PlayerStoreCommunity store) => _update(() {
        selectedStoreId = store.id;
        activeDmId = null;
      });

  void openDm(DirectMessageThread thread) => _update(() => activeDmId = thread.id);
  void closeDm() => _update(() => activeDmId = null);
  void selectChannel(CommunityChannel channel) => _update(() => activeChannelId = channel.id);
  void closeChannel() => _update(() => activeChannelId = null);

  void sendChannelMessage() {
    final text = messageController.text.trim();
    if (text.isEmpty || selectedStore == null || activeChannel == null) return;
    _update(() {
      selectedStore!.messages.add(CommunityMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        channelId: activeChannel!.id,
        author: _userName,
        role: 'PLAYER',
        timestamp: formatCommunityNow(),
        dateGroup: 'Today',
        avatarUrl: ProfileHeaderCard.savedAvatar,
        text: text,
      ));
      messageController.clear();
    });
  }

  void sendDmMessage() {
    final text = messageController.text.trim();
    if (text.isEmpty || activeDm == null) return;
    _update(() {
      activeDm!.messages.add(DirectMessageItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        senderName: _userName,
        senderAvatar: ProfileHeaderCard.savedAvatar,
        timestamp: formatCommunityNow(),
        dateGroup: 'Today',
        text: text,
        isMe: true,
      ));
      messageController.clear();
    });
  }

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }
}
