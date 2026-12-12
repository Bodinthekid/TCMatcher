import 'package:flutter/material.dart';
import '../../models/player/player_community_api_mapper.dart';
import '../../models/player/player_community_models.dart';
import '../../services/player/dm_thread_service.dart';
import '../../services/shared/auth_services.dart';
import '../../services/shared/community_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/community/player_dm_sync_helper.dart';
import '../../utils/community_time_formatter.dart';
import '../../widgets/player/community/community_dm_chat_view.dart';
import '../../widgets/player/profile/profile_header_card.dart';

class DirectMessageScreen extends StatefulWidget {
  final DirectMessageThread thread;
  final int? otherUserId;

  const DirectMessageScreen({
    super.key,
    required this.thread,
    this.otherUserId,
  });

  @override
  State<DirectMessageScreen> createState() => _DirectMessageScreenState();
}

class _DirectMessageScreenState extends State<DirectMessageScreen> {
  final _messageController = TextEditingController();
  bool _isSending = false;

  // Mensagens mostradas no ecrã (histórico da API + enviadas agora).
  late final List<DirectMessageItem> _messages =
      List<DirectMessageItem>.of(widget.thread.messages);

  DirectMessageThread get _currentThread =>
      PlayerDmSyncHelper.copyThread(widget.thread, messages: _messages);

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  // Carrega o histórico da conversa (se houver) a partir da API.
  Future<void> _loadHistory() async {
    final otherUserId = _resolveOtherUserId();
    if (otherUserId == null) return;
    try {
      final raw = await CommunityService.fetchDirectMessages(otherUserId);
      final items = raw.whereType<Map>().map((m) {
        final item = PlayerCommunityApiMapper.toDirectMessageItem(
          Map<String, dynamic>.from(m),
        );
        final sentAt = DateTime.tryParse(item.timestamp);
        return DirectMessageItem(
          id: item.id,
          senderName: item.senderName,
          senderAvatar: item.senderAvatar,
          timestamp: sentAt == null
              ? item.timestamp
              : PlayerDmSyncHelper.formatShortTime(sentAt),
          dateGroup: item.dateGroup,
          text: item.text,
          isMe: item.isMe,
        );
      }).toList();
      if (!mounted || items.isEmpty) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(items);
      });
    } catch (_) {
      // Sem histórico (ou sem rede): a conversa abre vazia.
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  int? _resolveOtherUserId() {
    if (widget.otherUserId != null && widget.otherUserId! > 0) {
      return widget.otherUserId;
    }
    final parsed = int.tryParse(widget.thread.id.trim());
    if (parsed != null && parsed > 0) {
      return parsed;
    }
    return null;
  }

  Future<void> _sendMessage() async {
    if (_isSending) return;
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final otherUserId = _resolveOtherUserId();
    if (otherUserId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not identify the recipient user ID.'),
        ),
      );
      return;
    }

    setState(() => _isSending = true);

    try {
      await CommunityService.sendDirectMessage(
        otherUserId: otherUserId,
        content: text,
      );

      if (!mounted) return;
      final now = formatCommunityNow();
      final item = DirectMessageItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        senderName: AuthService.currentUserName ?? 'You',
        senderAvatar: ProfileHeaderCard.savedAvatar,
        timestamp: now,
        dateGroup: 'Today',
        text: text,
        isMe: true,
      );

      setState(() {
        _messages.add(item);
        _messageController.clear();
      });

      DmThreadService.upsertThread(_currentThread);
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CommunityDmChatView(
          thread: _currentThread,
          messageController: _messageController,
          onBack: () => Navigator.pop(context),
          onSend: _sendMessage,
        ),
      ),
    );
  }
}