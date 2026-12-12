import 'package:flutter/material.dart';
import '../../models/player/player_community_models.dart';
import '../../screens/player/direct_message_screen.dart';
import '../../theme/app_colors.dart';

/// Abre a conversa direta com um jogador (não precisa de ser conexão).
void openDirectMessage(
  BuildContext context, {
  required int userId,
  required String name,
  String? username,
  String? avatarUrl,
  Color statusColor = AppColors.statusAvailable,
  String statusLabel = 'Available to Play',
  String favoriteGame = 'TCG',
}) {
  final cleanUsername = (username == null || username.trim().isEmpty)
      ? name.toLowerCase().replaceAll(RegExp(r'\s+'), '')
      : username.trim().replaceFirst('@', '');
  final thread = DirectMessageThread(
    id: '$userId',
    playerName: name,
    username: cleanUsername,
    avatarUrl: avatarUrl ?? '',
    statusColor: statusColor,
    statusLabel: statusLabel,
    favoriteGame: favoriteGame,
    lastTime: '',
    messages: <DirectMessageItem>[],
  );
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => DirectMessageScreen(thread: thread, otherUserId: userId),
    ),
  );
}
