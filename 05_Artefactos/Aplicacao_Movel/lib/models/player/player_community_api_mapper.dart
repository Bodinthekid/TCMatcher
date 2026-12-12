import 'package:flutter/material.dart';
import '../../services/shared/auth_services.dart';
import '../../utils/community/community_presence_resolver.dart';
import '../store/store_community_models.dart';
import 'player_community_models.dart';

/// Converte respostas da API (Map<String, dynamic>) para os modelos da UI do jogador.
class PlayerCommunityApiMapper {
  // Paleta de cores usada como fallback visual para avatares/badges.
  static const List<Color> _palette = [
    Color(0xFF7C4DFF),
    Color(0xFF00BFA5),
    Color(0xFFFF6D00),
    Color(0xFF2979FF),
    Color(0xFFD500F9),
    Color(0xFF00C853),
  ];

  // Converte um ID dinâmico (int, String, etc.) para int com segurança.
  static int? parseId(dynamic raw) {
    if (raw is int) return raw;
    if (raw == null) return null;
    return int.tryParse(raw.toString());
  }

  // Converte valores numéricos vindos da API com fallback seguro.
  static int _parseInt(dynamic raw, {int fallback = 0}) {
    if (raw is int) return raw;
    if (raw == null) return fallback;
    return int.tryParse(raw.toString()) ?? fallback;
  }

  // Interpreta flags booleanas ou numéricas (1/0, true/false) vindas do backend.
  static bool _parseBool(dynamic raw) {
    return raw == true ||
        raw == 1 ||
        raw?.toString() == '1' ||
        raw?.toString().toLowerCase() == 'true';
  }

  // Verifica se o utilizador atual já faz parte da comunidade.
  static bool isMember(Map<String, dynamic> map) {
    return _parseBool(map['is_member'] ?? map['isMember']);
  }

  // Gera até duas iniciais a partir do nome da comunidade.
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

  // Gera uma cor determinística a partir de uma chave (ID ou nome).
  static Color colorFromKey(String key) {
    final hash =
        key.codeUnits.fold<int>(0, (acc, c) => (acc * 31 + c) & 0x7fffffff);
    return _palette[hash % _palette.length];
  }

  // Mapeia uma comunidade da API para PlayerStoreCommunity.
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
      iconUrl: map['icon_url']?.toString() ?? map['avatar_url']?.toString(),
      accentColor: colorFromKey(idStr.isEmpty ? name : idStr),
      onlineCount: onlineCount,
      memberCount: memberCount,
      unreadCount: _parseInt(map['unread_count'] ?? map['unreadCount']),
      isPrivate: isPrivate,
      hasPendingJoinRequest: hasPendingJoinRequest,
      channels: channels,
      members: members,
      messages: messages,
    );
  }

  // Mapeia uma mensagem de canal da API para CommunityMessage.
  static CommunityMessage toCommunityMessage(
    Map<String, dynamic> map, {
    required String channelId,
  }) {
    final author = (map['sender_name'] ??
            map['sender_username'] ??
            map['author'] ??
            'Member')
        .toString();
    final role = (map['sender_role'] ?? map['role'] ?? 'PLAYER').toString();
    final sentAt = (map['sent_at'] ?? map['timestamp'] ?? '').toString();

    return CommunityMessage(
      id: (map['id'] ?? '').toString(),
      channelId: channelId,
      author: author,
      role: role,
      timestamp: sentAt,
      dateGroup: (map['date_group'] ?? map['dateGroup'] ?? 'Today').toString(),
      avatarUrl: (map['sender_avatar_url'] ?? map['avatar_url'] ?? '').toString(),
      text: (map['content'] ?? map['text'] ?? '').toString(),
    );
  }

  // Mapeia uma mensagem direta (DM) da API para DirectMessageItem.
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
      timestamp: (map['sent_at'] ?? map['timestamp'] ?? '').toString(),
      dateGroup: (map['date_group'] ?? map['dateGroup'] ?? 'Today').toString(),
      text: (map['content'] ?? map['text'] ?? '').toString(),
      isMe: isMe,
    );
  }

  // Mapeia uma conversa direta (DM) para DirectMessageThread.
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
    final rawUsername = (rawThread['username'] ?? '').toString().trim();
    final username = rawUsername.isNotEmpty
        ? (rawUsername.startsWith('@') ? rawUsername : '@$rawUsername')
        : '@${playerName.toLowerCase().replaceAll(RegExp(r'\s+'), '')}';

    final presence = CommunityPresenceResolver.resolveFromMap(rawThread);

    final parsedMessages = overrideMessages ??
        ((rawThread['messages'] is List)
            ? (rawThread['messages'] as List)
                .whereType()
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