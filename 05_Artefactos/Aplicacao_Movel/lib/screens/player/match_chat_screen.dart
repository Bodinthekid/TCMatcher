import 'package:flutter/material.dart';
import '../../models/player/match_models.dart';
import '../../models/player/player_community_models.dart';
import '../../services/player/match_service.dart';
import '../../services/shared/app_polling_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/community/player_dm_sync_helper.dart';
import '../../utils/game_visuals.dart';
import '../../widgets/player/community/dm_input_bar.dart';
import '../../widgets/player/community/dm_message_row.dart';
import '../../widgets/shared/shared_widgets.dart';

/// Chat de grupo de uma mesa multiplayer (ex.: Commander).
/// Atualiza a cada 2 s enquanto está aberto.
class MatchChatScreen extends StatefulWidget {
  final ActiveMatch match;

  const MatchChatScreen({super.key, required this.match});

  @override
  State<MatchChatScreen> createState() => _MatchChatScreenState();
}

class _MatchChatScreenState extends State<MatchChatScreen> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<DirectMessageItem> _messages = [];

  int _lastId = 0;
  bool _canSend = true;
  bool _isLoading = true;
  bool _isSending = false;
  String? _error;

  String get _pollKey => 'match_chat_${widget.match.id}';

  @override
  void initState() {
    super.initState();
    _load();
    AppPollingManager.instance.setChatCallback(_pollKey, _load, autoStart: true);
  }

  @override
  void dispose() {
    AppPollingManager.instance.removeChatCallback(_pollKey);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  DirectMessageItem _toItem(Map<String, dynamic> m) {
    final sentAt = DateTime.tryParse('${m['sent_at']}');
    return DirectMessageItem(
      id: '${m['id']}',
      senderName: (m['sender_name'] ?? 'Player').toString(),
      senderAvatar: (m['sender_avatar_url'] ?? '').toString(),
      timestamp: sentAt == null ? '' : PlayerDmSyncHelper.formatShortTime(sentAt),
      dateGroup: 'Table chat',
      text: (m['content'] ?? '').toString(),
      isMe: m['is_me'] == true,
    );
  }

  // Busca só as mensagens novas (depois da última que já temos).
  Future<void> _load() async {
    try {
      final page = await MatchService.fetchChat(widget.match.id, afterId: _lastId);
      if (!mounted) return;
      final atBottom = !_scroll.hasClients ||
          _scroll.position.pixels >= _scroll.position.maxScrollExtent - 40;
      setState(() {
        _canSend = page.canSend;
        _isLoading = false;
        _error = null;
        for (final m in page.messages) {
          final id = int.tryParse('${m['id']}') ?? 0;
          if (id <= _lastId) continue;
          _lastId = id;
          _messages.add(_toItem(m));
        }
      });
      if (page.messages.isNotEmpty && atBottom) _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _isSending || !_canSend) return;
    setState(() => _isSending = true);
    try {
      await MatchService.sendChat(widget.match.id, text);
      _input.clear();
      await _load();
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Widget _header() {
    final match = widget.match;
    final visuals = GameVisuals.of(match.gameId);
    final players = match.participants.where((p) => p.isAccepted).toList();
    final shown = players.length > 4 ? 4 : players.length;

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 10, 12, 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 22),
          ),
          Icon(visuals.icon, color: visuals.color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${match.formatName} table',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  players.map((p) => p.isMe ? 'You' : p.name.split(' ').first).join(', '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 28.0 + (shown > 0 ? shown - 1 : 0) * 16.0,
            height: 28,
            child: Stack(
              children: [
                for (var i = 0; i < shown; i++)
                  Positioned(
                    left: i * 16.0,
                    child: UserAvatar(
                      imageUrl: players[i].avatarUrl,
                      size: 28,
                      statusColor: AppColors.statusOnline,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null && _messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }
    if (_messages.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Say hi to your table and agree on a place and time.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
          ),
        ),
      );
    }
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _messages.length,
      itemBuilder: (_, i) => DmMessageRow(item: _messages[i]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Expanded(child: _body()),
            if (_canSend)
              DmInputBar(
                controller: _input,
                username: 'table',
                hintText: 'Message your table',
                onSend: _send,
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                color: AppColors.surface,
                child: const Text(
                  'This match has ended. The chat is read-only.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
