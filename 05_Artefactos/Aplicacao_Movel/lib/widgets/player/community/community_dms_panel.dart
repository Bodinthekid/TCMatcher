import 'package:flutter/material.dart';
import '../../../models/player/player_community_models.dart';
import '../../../services/shared/avatar_services.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/community/dm_search_helper.dart';
import 'community_search_pill.dart';
import 'dm_active_card.dart';
import 'dm_connections_sheet.dart';
import 'dm_thread_tile.dart';

class CommunityDmsPanel extends StatefulWidget {
  final List<DirectMessageThread> threads;

  /// Contactos conectados disponíveis para iniciar um novo chat de DM.
  /// Cada mapa pode conter chaves como: id/user_id, name/player_name,
  /// username, avatar_url, status_label/presence_status_name/presence_status_code,
  /// favorite_game.
  final List<Map<String, dynamic>> connectedContacts;

  final ValueChanged<DirectMessageThread> onThreadTap;

  /// Chamado quando o utilizador seleciona uma conexão ainda sem thread ativa.
  /// Se não for fornecido, cria um `DirectMessageThread` a partir do contacto
  /// e dispara `onThreadTap`.
  final ValueChanged<DirectMessageThread>? onStartNewDm;

  const CommunityDmsPanel({
    super.key,
    required this.threads,
    this.connectedContacts = const [],
    required this.onThreadTap,
    this.onStartNewDm,
  });

  @override
  State<CommunityDmsPanel> createState() => _CommunityDmsPanelState();
}

class _CommunityDmsPanelState extends State<CommunityDmsPanel> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Resolve cor e rótulo de status alinhados aos estados do perfil
  /// (`Online`, `Available to Play`, `Offline`).
  ({String label, Color color}) _resolveStatus(Map<String, dynamic> contact) {
    final raw = (contact['presence_status_code'] ??
            contact['presence_status_name'] ??
            contact['status_label'] ??
            contact['status'] ??
            '')
        .toString()
        .trim()
        .toLowerCase();

    if (raw == '1' || raw == 'online') {
      return (label: 'Online', color: AppColors.statusOnline);
    }
    if (raw == '2' ||
        raw == 'available_to_play' ||
        raw == 'available to play') {
      return (label: 'Available to Play', color: AppColors.statusAvailable);
    }
    if (raw == '3' || raw == 'offline') {
      return (label: 'Offline', color: AppColors.statusOffline);
    }

    return (
      label: 'Available to Play',
      color: AppColors.statusAvailable,
    );
  }

  /// Converte um contacto conectado num `DirectMessageThread` para abrir o chat.
  DirectMessageThread _threadFromContact(Map<String, dynamic> contact) {
    final id = (contact['id'] ?? contact['user_id'] ?? '').toString().trim();
    final name =
        (contact['name'] ?? contact['player_name'] ?? 'Player').toString().trim();
    final rawUsername = (contact['username'] ?? '').toString().trim();
    final username = rawUsername.isNotEmpty
        ? (rawUsername.startsWith('@') ? rawUsername : '@$rawUsername')
        : '@${name.toLowerCase().replaceAll(RegExp(r'\s+'), '')}';
    final avatarUrl =
        (contact['avatar_url'] ?? contact['avatarUrl'] ?? '').toString().trim();
    final favoriteGame =
        (contact['favorite_game'] ?? contact['favoriteGame'] ?? '').toString();
    final status = _resolveStatus(contact);

    return DirectMessageThread(
      id: id,
      playerName: name.isEmpty ? 'Player' : name,
      username: username,
      avatarUrl: avatarUrl,
      statusColor: status.color,
      statusLabel: status.label,
      favoriteGame: favoriteGame,
      lastTime: '',
      unreadCount: 0,
      messages: const [],
    );
  }

  /// Abre a conversa com o contacto: reutiliza a thread existente, se houver,
  /// ou cria uma nova a partir do contacto.
  void _startChatWithContact(Map<String, dynamic> contact) {
    final id = DmSearchHelper.contactId(contact);
    final existing = widget.threads.where((t) => t.id.trim() == id).firstOrNull;
    if (id.isNotEmpty && existing != null) {
      widget.onThreadTap(existing);
      return;
    }

    final newThread = _threadFromContact(contact);
    if (widget.onStartNewDm != null) {
      widget.onStartNewDm!(newThread);
    } else {
      widget.onThreadTap(newThread);
    }
  }

  void _openConnectionsSheet() {
    FocusScope.of(context).unfocus();
    showDmConnectionsSheet(
      context: context,
      contacts: widget.connectedContacts,
      onSelect: _startChatWithContact,
    );
  }

  /// Ordena as threads em stack (LIFO):
  /// 1) Quem tem mensagens não lidas mais recentes sobe na pilha;
  /// 2) Mantém a ordem recebida (onde o item mais recente já vem no topo).
  List<DirectMessageThread> _orderedThreadsStack(List<DirectMessageThread> list) {
    final unread = list.where((t) => t.unreadCount > 0).toList();
    final read = list.where((t) => t.unreadCount == 0).toList();
    return [...unread, ...read];
  }

  @override
  Widget build(BuildContext context) {
    final query = DmSearchHelper.normalize(_searchController.text);

    // Usuários não-offline para o carrossel de ativos quando a busca está vazia
    final active = widget.threads
        .where((t) => t.statusColor != AppColors.statusOffline)
        .toList();

    // Filtra conversas existentes pela busca
    final matchingThreads = _orderedThreadsStack(
      widget.threads.where((t) {
        if (query.isEmpty) return true;
        return DmSearchHelper.normalize(t.playerName).contains(query) ||
            DmSearchHelper.normalize(t.username).contains(query) ||
            DmSearchHelper.normalize(t.lastMessagePreview).contains(query);
      }).toList(),
    );

    // IDs e usernames já presentes nas threads encontradas para evitar duplicar
    final existingIds = matchingThreads.map((t) => t.id.trim()).toSet();
    final existingUsernames = matchingThreads
        .map((t) => DmSearchHelper.normalize(t.username))
        .where((u) => u.isNotEmpty)
        .toSet();

    // Ao pesquisar, também permite iniciar novo chat com conexões aceites
    final matchingNewContacts = query.isEmpty
        ? <Map<String, dynamic>>[]
        : widget.connectedContacts.where((c) {
            final id = DmSearchHelper.contactId(c);
            final username =
                DmSearchHelper.normalize((c['username'] ?? '').toString());

            final alreadyInThreads = existingIds.contains(id) ||
                (username.isNotEmpty && existingUsernames.contains(username));
            if (alreadyInThreads) return false;

            return DmSearchHelper.contactMatches(c, query);
          }).toList();

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(22)),
        border: Border(
          top: BorderSide(color: AppColors.cardBorder),
          left: BorderSide(color: AppColors.cardBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Messages',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: CommunitySearchPill(
                        controller: _searchController,
                        hintText: 'Search DMs or connections',
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: AppColors.primaryPurple,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'New message',
                        onPressed: _openConnectionsSheet,
                        icon: const Icon(
                          Icons.add_comment_rounded,
                          color: Colors.white,
                          size: 19,
                        ),
                        constraints: const BoxConstraints.tightFor(
                          width: 38,
                          height: 38,
                        ),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (active.isNotEmpty && query.isEmpty)
            SizedBox(
              height: 94,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                scrollDirection: Axis.horizontal,
                itemCount: active.length,
                itemBuilder: (_, i) => DmActiveCard(
                  thread: active[i],
                  onTap: () => widget.onThreadTap(active[i]),
                ),
              ),
            ),
          const Divider(color: AppColors.cardBorder, height: 1),
          Expanded(
            child: (matchingThreads.isEmpty && matchingNewContacts.isEmpty)
                ? const Center(
                    child: Text(
                      'No conversations or connections found',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    children: [
                      ...matchingThreads.map(
                        (thread) => DmThreadTile(
                          thread: thread,
                          onTap: () => widget.onThreadTap(thread),
                        ),
                      ),
                      if (matchingNewContacts.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 12, 16, 6),
                          child: Text(
                            'START NEW CHAT · CONNECTIONS',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        ...matchingNewContacts.map((contact) {
                          final status = _resolveStatus(contact);
                          final name =
                              (contact['name'] ?? contact['player_name'] ?? 'Player')
                                  .toString();
                          final rawUser =
                              (contact['username'] ?? '').toString().trim();
                          final handle = rawUser.isEmpty
                              ? ''
                              : (rawUser.startsWith('@')
                                  ? rawUser
                                  : '@$rawUser');
                          final avatar = AvatarService.resolveAvatarUrl(
                            (contact['avatar_url'] ?? contact['avatarUrl'])
                                ?.toString(),
                          );

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            leading: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: AppColors.surfaceLight,
                                  backgroundImage: avatar != null
                                      ? NetworkImage(avatar)
                                      : null,
                                  onBackgroundImageError:
                                      avatar != null ? (_, _) {} : null,
                                  child: avatar == null
                                      ? Text(
                                          name.isNotEmpty
                                              ? name[0].toUpperCase()
                                              : '?',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        )
                                      : null,
                                ),
                                Positioned(
                                  right: -1,
                                  bottom: -1,
                                  child: Container(
                                    width: 13,
                                    height: 13,
                                    decoration: BoxDecoration(
                                      color: status.color,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.surface,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            title: Text(
                              name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              handle.isEmpty
                                  ? status.label
                                  : '$handle · ${status.label}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              color: AppColors.accentCyan,
                              size: 20,
                            ),
                            onTap: () => _startChatWithContact(contact),
                          );
                        }),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}