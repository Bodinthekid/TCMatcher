import '../../models/player/player_community_models.dart';

class DmStackTracker {
  /// IDs por ordem de atividade (último elemento = mais recente / topo da pilha).
  final List<String> _stackOrder = [];
  final Map<String, DateTime> _lastActivityAt = {};

  void bump(String threadId, {DateTime? activityAt}) {
    if (threadId.isEmpty) return;
    _lastActivityAt[threadId] = activityAt ?? DateTime.now();
    _stackOrder.remove(threadId);
    _stackOrder.add(threadId);
  }

  void recordIfNewer(String threadId, DateTime? candidateAt) {
    if (threadId.isEmpty || candidateAt == null) return;
    final current = _lastActivityAt[threadId];
    if (current == null || candidateAt.isAfter(current)) {
      bump(threadId, activityAt: candidateAt);
    }
  }

  List<DirectMessageThread> orderLifo(List<DirectMessageThread> threads) {
    for (final t in threads) {
      if (!_stackOrder.contains(t.id)) {
        _stackOrder.add(t.id);
      }
      _lastActivityAt.putIfAbsent(t.id, () => DateTime.now());
    }

    final byId = <String, DirectMessageThread>{
      for (final t in threads) t.id: t,
    };

    final unreadTop = <DirectMessageThread>[];
    final readBelow = <DirectMessageThread>[];
    final seen = <String>{};

    for (final id in _stackOrder.reversed) {
      final thread = byId[id];
      if (thread != null && seen.add(id)) {
        if (thread.unreadCount > 0) {
          unreadTop.add(thread);
        } else {
          readBelow.add(thread);
        }
      }
    }

    for (final thread in threads) {
      if (seen.add(thread.id)) {
        if (thread.unreadCount > 0) {
          unreadTop.add(thread);
        } else {
          readBelow.add(thread);
        }
      }
    }

    return [...unreadTop, ...readBelow];
  }
}