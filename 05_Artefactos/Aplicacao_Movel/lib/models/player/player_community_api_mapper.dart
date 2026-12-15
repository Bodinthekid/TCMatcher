// Converte o JSON da API das comunidades/mensagens nos modelos usados pelos ecrãs
// (comunidade, mensagem de canal, conversa de DM).
import 'package:flutter/material.dart';
import '../../services/shared/auth_services.dart';
import '../../services/shared/avatar_services.dart';
import '../../utils/community/community_presence_resolver.dart';
import '../store/store_community_models.dart';
import 'player_community_models.dart';

class PlayerCommunityApiMapper {
  static const List<Color> _palette = [
    Color(0xFF7C4DFF),
    Color(0xFF00BFA5),
    Color(0xFFFF6D00),
    Color(0xFF2979FF),
    Color(0xFFD500F9),
    Color(0xFF00C853),
  ];

  static int? parseId(dynamic raw) {
    if (raw is int) return raw;
    if (raw == null) return null;
    return int.tryParse(raw.toString());
  }

  static String _formatTimestamp(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return trimmed;
    final local = parsed.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static int _parseInt(dynamic raw, {int fallback = 0}) {
    if (raw is int) return raw;
    if (raw == null) return fallback;
    return int.tryParse(raw.toString()) ?? fallback;
  }

  static bool _parseBool(dynamic raw) {
    return raw == true ||
        raw == 1 ||
        raw?.toString() == '1' ||
        raw?.toString().toLowerCase() == 'true';
  }

  static bool isMember(Map<String, dynamic> map) {
    return _parseBool(map['is_member'] ?? map['isMember']);
  }

  static String buildInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'CM';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length.clamp(0, 2))
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static Color colorFromKey(String key) {
    final hash =
        key.codeUnits.fold<int>(0, (acc, c) => (acc * 31 + c) & 0x7fffffff);
    return _palette[hash % _palette.length];
  }

  /// Verificada = criada por uma loja (o servidor envia is_verified).
  static bool isVerifiedCommunity(Map<String, dynamic> map) =>
      _parseBool(map['is_verified'] ?? map['isVerified']);

  static PlayerStoreCommunity toPlayerStoreCommunity(
    Map<String, dynamic> map, {
    List<CommunityChannel> channels = const [],
    List<CommunityMember> members = const [],
    List<CommunityMessage> messages = const [],
  }) {
    final idStr = (map['id'] ?? '').toString();
    final name = (map['name'] ?? map['store_name'] ?? 'Community').toString();
    final memberCount = _parseInt(
      map['member_count'] ?? map['members_count'] ?? map['memberCount'],
      fallback: members.length,
    );
    final onlineCount = _parseInt(
      map['online_count'] ?? map['onlineCount'],
      fallback: memberCount > 0 ? 1 : 0,
    );

    final isPrivate = _parseBool(map['is_private'] ?? map['isPrivate']);

    final rawStatus =
        (map['join_request_status'] ?? map['request_status'] ?? '')
            .toString()
            .toUpperCase();
    final hasPendingJoinRequest = _parseBool(
          map['has_pending_request'] ??
              map['hasPendingRequest'] ??
              map['pending_request'],
        ) ||
        rawStatus == 'PENDING';

    return PlayerStoreCommunity(
      id: idStr,
      name: name,
      initials: buildInitials(name),
      iconUrl: AvatarService.resolveAvatarUrl(
          map['icon_url']?.toString() ?? map['avatar_url']?.toString()),
      accentColor: colorFromKey(idStr.isEmpty ? name : idStr),
      onlineCount: onlineCount,
      memberCount: memberCount,
      unreadCount: _parseInt(map['unread_count'] ?? map['unreadCount']),
      isPrivate: isPrivate,
      hasPendingJoinRequest: hasPendingJoinRequest,
      isVerified: isVerifiedCommunity(map),
      channels: channels,
      members: members,
      messages: messages,
    );
  }

  static CommunityMessage toCommunityMessage(
    Map<String, dynamic> map, {
    required String channelId,
  }) {
    final author = (map['sender_name'] ??
            map['sender_username'] ??
            map['author'] ??
            'Member')
        .toString();
    // Lojas aparecem com o selo STORE (conta do tipo 2)
    final accountType = parseId(map['sender_account_type_id']);
    final role = accountType == 2
        ? 'STORE'
        : (map['sender_role'] ?? map['role'] ?? 'PLAYER').toString();
    final sentAt = (map['sent_at'] ?? map['timestamp'] ?? '').toString();

    return CommunityMessage(
      id: (map['id'] ?? '').toString(),
      channelId: channelId,
      author: author,
      role: role,
      timestamp: _formatTimestamp(sentAt),
      dateGroup: (map['date_group'] ?? map['dateGroup'] ?? 'Today').toString(),
      avatarUrl: (map['sender_avatar_url'] ?? map['avatar_url'] ?? '').toString(),
      text: (map['content'] ?? map['text'] ?? '').toString(),
    );
  }

  static DirectMessageItem toDirectMessageItem(Map<String, dynamic> map) {
    final senderId = parseId(map['sender_id']);
    final currentUserId = AuthService.currentUserId;
    final isMe = map['isMe'] == true ||
        (senderId != null && currentUserId != null && senderId == currentUserId);

    return DirectMessageItem(
      id: (map['id'] ?? '').toString(),
      senderName:
          (map['sender_name'] ?? map['sender_username'] ?? 'User').toString(),
      senderAvatar: (map['sender_avatar_url'] ?? '').toString(),
      timestamp: _formatTimestamp((map['sent_at'] ?? map['timestamp'] ?? '').toString()),
      dateGroup: (map['date_group'] ?? map['dateGroup'] ?? 'Today').toString(),
      text: (map['content'] ?? map['text'] ?? '').toString(),
      isMe: isMe,
    );
  }

  static DirectMessageThread toDirectMessageThread(
    Map<String, dynamic> rawThread, {
    List<DirectMessageItem>? overrideMessages,
  }) {
    final idStr = (rawThread['other_user_id'] ??
            rawThread['user_id'] ??
            rawThread['userId'] ??
            rawThread['id'] ??
            '')
        .toString()
        .trim();
    final playerName = (rawThread['playerName'] ??
            rawThread['player_name'] ??
            rawThread['name'] ??
            'Player')
        .toString()
        .trim();
    final rawUsername = (rawThread['username'] ?? '')
        .toString()
        .trim()
        .replaceFirst(RegExp(r'^@+'), '');
    final username = rawUsername.isNotEmpty
        ? rawUsername
        : playerName.toLowerCase().replaceAll(RegExp(r'\s+'), '');

    final presence = CommunityPresenceResolver.resolveFromMap(rawThread);

    final parsedMessages = overrideMessages ??
        ((rawThread['messages'] is List)
            ? (rawThread['messages'] as List)
                .whereType<Map>()
                .map((m) =>
                    toDirectMessageItem(Map<String, dynamic>.from(m)))
                .toList()
            : <DirectMessageItem>[]);

    return DirectMessageThread(
      id: idStr,
      playerName: playerName.isEmpty ? 'Player' : playerName,
      username: username,
      avatarUrl:
          (rawThread['avatarUrl'] ?? rawThread['avatar_url'] ?? '').toString(),
      statusColor: (rawThread['statusColor'] is Color)
          ? rawThread['statusColor'] as Color
          : presence.color,
      statusLabel: (rawThread['statusLabel'] ?? presence.label).toString(),
      favoriteGame:
          (rawThread['favoriteGame'] ?? rawThread['favorite_game'] ?? 'TCG')
              .toString(),
      lastTime: (rawThread['lastTime'] ??
              rawThread['last_time'] ??
              (parsedMessages.isNotEmpty ? parsedMessages.last.timestamp : ''))
          .toString(),
      unreadCount:
          _parseInt(rawThread['unreadCount'] ?? rawThread['unread_count']),
      messages: parsedMessages,
    );
  }
}
