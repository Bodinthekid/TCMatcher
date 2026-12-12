import 'package:flutter/foundation.dart' show debugPrint;
import '../../models/player/player_community_models.dart';

class CommunityUnreadStackTracker {
  // Muda para `kDebugMode` para voltar a ver o rastreio de não lidas na consola.
  static final bool _debugUnread = false;

  final List<String> _order = [];
  final Map<String, int> _lastServerUnread = {};
  final Map<String, DateTime?> _lastSeenActivity = {};
  final Map<String, int> _readBaseline = {};
  String _lastDebugSignature = '';

  DateTime _activityOf(String id) =>
      _lastSeenActivity[id] ?? DateTime.fromMillisecondsSinceEpoch(0);

  void markRead(String storeId) {
    if (storeId.isNotEmpty) {
      _readBaseline[storeId] = _lastServerUnread[storeId] ?? 0;
    }
  }

  int resolveUnread({
    required String id,
    required int serverUnread,
    required DateTime? activityAt,
    required bool isViewingStoreChannel,
    required List<String> bumped,
  }) {
    final hasBaseline = _lastSeenActivity.containsKey(id);
    final prevActivity = _lastSeenActivity[id];
    final prevServerUnread = _lastServerUnread[id] ?? 0;

    final activityAdvanced = hasBaseline &&
        activityAt != null &&
        (prevActivity == null || activityAt.isAfter(prevActivity));
    final serverUnreadIncreased = hasBaseline && serverUnread > prevServerUnread;

    if (!hasBaseline || activityAdvanced) {
      _lastSeenActivity[id] = activityAt;
    }
    _lastServerUnread[id] = serverUnread;

    if (isViewingStoreChannel) {
      _readBaseline[id] = serverUnread;
      return 0;
    }

    var baseline = _readBaseline[id];
    if (baseline != null && serverUnread < baseline) {
      baseline = serverUnread;
      _readBaseline[id] = baseline;
    }

    final effective =
        serverUnread > (baseline ?? 0) ? serverUnread - (baseline ?? 0) : 0;
    if (effective > 0 && (activityAdvanced || serverUnreadIncreased)) {
      bumped.add(id);
    }
    return effective;
  }

  List<PlayerStoreCommunity> orderStores({
    required List<PlayerStoreCommunity> built,
    required List<String> bumped,
    String? selectedStoreId,
    String? activeChannelId,
  }) {
    if (bumped.isNotEmpty) {
      bumped.sort((a, b) => _activityOf(a).compareTo(_activityOf(b)));
      for (final id in bumped) {
        _order
          ..remove(id)
          ..add(id);
      }
    }

    final presentIds = built.map((s) => s.id).toSet();
    _order.removeWhere((id) => !presentIds.contains(id));
    _lastServerUnread.removeWhere((id, _) => !presentIds.contains(id));
    _lastSeenActivity.removeWhere((id, _) => !presentIds.contains(id));
    _readBaseline.removeWhere((id, _) => !presentIds.contains(id));

    final byId = {for (final s in built) s.id: s};
    _order.removeWhere((id) => (byId[id]?.unreadCount ?? 0) == 0);

    final missing = built
        .where((s) => s.unreadCount > 0 && !_order.contains(s.id))
        .map((s) => s.id)
        .toList()
      ..sort((a, b) => _activityOf(a).compareTo(_activityOf(b)));
    _order.addAll(missing);

    final ordered = <PlayerStoreCommunity>[];
    final placed = <String>{};
    for (final id in _order.reversed) {
      final item = byId[id];
      if (item != null && placed.add(id)) ordered.add(item);
    }
    for (final item in built) {
      if (placed.add(item.id)) ordered.add(item);
    }

    _log(ordered, selectedStoreId, activeChannelId);
    return ordered;
  }

  void _log(
    List<PlayerStoreCommunity> stores,
    String? selectedStoreId,
    String? activeChannelId,
  ) {
    if (!_debugUnread) return;
    final sig =
        '${stores.map((s) => '${s.name}(${s.unreadCount})').join(' | ')} '
        'stack=${_order.reversed.join(',')} '
        'sel=$selectedStoreId ch=$activeChannelId';
    if (sig == _lastDebugSignature) return;
    _lastDebugSignature = sig;
    debugPrint('[unread] $sig');
  }
}