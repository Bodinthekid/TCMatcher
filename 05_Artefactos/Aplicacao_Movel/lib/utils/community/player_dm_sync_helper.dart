// Junta as conversas de DM vindas da API com as que já estão no ecrã, sem perder
// a ordem nem as mensagens já carregadas.
import '../../models/player/player_community_api_mapper.dart';
import '../../models/player/player_community_models.dart';
import '../../utils/community/community_presence_resolver.dart';
import '../../utils/community/dm_stack_tracker.dart';
import '../../utils/community_time_formatter.dart';

class PlayerDmSyncHelper {
  static DirectMessageThread copyThread(
    DirectMessageThread t, {
    String? lastTime,
    int? unreadCount,
    List<DirectMessageItem>? messages,
  }) {
    return DirectMessageThread(
      id: t.id,
      playerName: t.playerName,
      username: t.username,
      avatarUrl: t.avatarUrl,
      statusColor: t.statusColor,
      statusLabel: t.statusLabel,
      favoriteGame: t.favoriteGame,
      lastTime: lastTime ?? t.lastTime,
      unreadCount: unreadCount ?? t.unreadCount,
      messages: messages ?? t.messages,
    );
  }

  static List<Map<String, dynamic>> parseContacts(dynamic rawContacts) {
    if (rawContacts is! List) return const [];
    return rawContacts
        .whereType<Map>()
        .map((c) => Map<String, dynamic>.from(c))
        .toList();
  }

  static String formatShortTime(DateTime dt, {String fallback = ''}) {
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final formatted = '$hh:$mm';
    return formatted.isNotEmpty ? formatted : fallback;
  }

  static List<DirectMessageThread> syncThreads({
    required dynamic rawThreads,
    required List<dynamic> rawActiveMessages,
    required List<DirectMessageThread> currentThreads,
    required String? activeDmId,
    required DmStackTracker dmStack,
    required int Function(dynamic) toInt,
    required DateTime? Function(dynamic) toDate,
  }) {
    final existingById = {for (final t in currentThreads) t.id: t};
    var result = currentThreads;

    if (rawThreads is List && rawThreads.isNotEmpty) {
      final merged = <DirectMessageThread>[];
      for (final raw in rawThreads.whereType<Map>()) {
        final m = Map<String, dynamic>.from(raw);
        final threadId =
            '${m['other_user_id'] ?? m['user_id'] ?? m['id'] ?? ''}'.trim();
        if (threadId.isEmpty) continue;

        final prev = existingById[threadId];
        final presence = CommunityPresenceResolver.resolveFromMap(m);
        final playerName =
            '${m['name'] ?? m['player_name'] ?? prev?.playerName ?? 'Player'}'
                .trim();
        final rawUser = '${m['username'] ?? prev?.username ?? ''}'
            .trim()
            .replaceFirst(RegExp(r'^@+'), '');
        final username = rawUser.isNotEmpty
            ? rawUser
            : playerName.toLowerCase().replaceAll(RegExp(r'\s+'), '');
        final avatarUrl = '${m['avatar_url'] ?? prev?.avatarUrl ?? ''}'.trim();
        final lastMsgAt =
            toDate(m['last_message_at'] ?? m['lastMessageAt'] ?? m['sent_at']);
        dmStack.recordIfNewer(threadId, lastMsgAt);

        final formattedTime = lastMsgAt != null
            ? formatShortTime(lastMsgAt, fallback: formatCommunityNow())
            : (prev?.lastTime ?? '');
        final preview = '${m['last_message'] ?? m['lastMessage'] ?? ''}';
        final messages = (prev != null && prev.messages.isNotEmpty)
            ? prev.messages
            : (preview.isNotEmpty
                ? [
                    DirectMessageItem(
                      id: 'preview_$threadId',
                      senderName: playerName,
                      senderAvatar: avatarUrl,
                      timestamp: formattedTime,
                      dateGroup: 'Recent',
                      text: preview,
                      isMe: false,
                    ),
                  ]
                : const <DirectMessageItem>[]);

        merged.add(DirectMessageThread(
          id: threadId,
          playerName: playerName.isEmpty ? 'Player' : playerName,
          username: username,
          avatarUrl: avatarUrl,
          statusColor: presence.color,
          statusLabel: presence.label,
          favoriteGame: prev?.favoriteGame ?? '',
          lastTime: formattedTime,
          unreadCount: activeDmId == threadId
              ? 0
              : toInt(m['unread_count'] ?? m['unreadCount']),
          messages: messages,
        ));
      }

      for (final prev in existingById.values) {
        if (!merged.any((t) => t.id == prev.id)) merged.add(prev);
      }
      result = dmStack.orderLifo(merged);
    }

    if (activeDmId != null) {
      final parsedDms = rawActiveMessages
          .whereType<Map>()
          .map((m) => PlayerCommunityApiMapper.toDirectMessageItem(
                Map<String, dynamic>.from(m),
              ))
          .toList();

      result = dmStack.orderLifo(
        result.map((t) {
          if (t.id != activeDmId) return t;
          if (parsedDms.isNotEmpty) {
            dmStack.bump(t.id, activityAt: DateTime.now());
          }
          return copyThread(
            t,
            lastTime:
                parsedDms.isNotEmpty ? parsedDms.last.timestamp : t.lastTime,
            unreadCount: 0,
            messages: parsedDms.isNotEmpty ? parsedDms : t.messages,
          );
        }).toList(),
      );
    }

    return result;
  }
}
