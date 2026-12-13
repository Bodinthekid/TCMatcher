// Guarda em memória as conversas de mensagens diretas abertas no telemóvel
// (para abrir/atualizar uma conversa a partir do perfil de um jogador).
import 'package:flutter/material.dart';
import '../../data/player/player_community_dms_mock.dart';
import '../../models/player/player_community_models.dart';

class DmThreadService {
  static final List<DirectMessageThread> _threads =
      PlayerCommunityDmsMock.buildDmThreads();

  static List<DirectMessageThread> get threads => _threads;

  static DirectMessageThread findOrCreate({
    required String playerName,
    required String handle,
    required String avatarUrl,
    required String statusLabel,
    required Color statusColor,
  }) {
    final cleanUsername = handle
        .split(' · ')
        .first
        .replaceFirst('@', '')
        .trim()
        .toLowerCase();
    final normalizedName = playerName.trim().toLowerCase();

    for (final t in _threads) {
      if (t.username.toLowerCase() == cleanUsername ||
          t.playerName.toLowerCase() == normalizedName) {
        return t;
      }
    }

    final created = DirectMessageThread(
      id: 'dm_${DateTime.now().millisecondsSinceEpoch}',
      playerName: playerName,
      username: cleanUsername.isEmpty
          ? normalizedName.replaceAll(' ', '')
          : cleanUsername,
      avatarUrl: avatarUrl,
      statusColor: statusColor,
      statusLabel: statusLabel,
      favoriteGame: 'TCG',
      lastTime: 'Now',
      messages: [],
    );
    _threads.insert(0, created);
    return created;
  }

  static void upsertThread(DirectMessageThread thread) {
    final index = _threads.indexWhere((t) => t.id == thread.id);
    if (index >= 0) {
      _threads[index] = thread;
    } else {
      _threads.insert(0, thread);
    }
  }
}