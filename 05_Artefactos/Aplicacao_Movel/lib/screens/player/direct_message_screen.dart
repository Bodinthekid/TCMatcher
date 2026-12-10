import 'package:flutter/material.dart';
import '../../models/player/player_community_models.dart';
import '../../services/shared/auth_services.dart';
import '../../theme/app_colors.dart';
import '../../utils/community_time_formatter.dart';
import '../../widgets/player/community/community_dm_chat_view.dart';
import '../../widgets/player/profile/profile_header_card.dart';

class DirectMessageScreen extends StatefulWidget {
  final DirectMessageThread thread;

  const DirectMessageScreen({super.key, required this.thread});

  @override
  State<DirectMessageScreen> createState() => _DirectMessageScreenState();
}

class _DirectMessageScreenState extends State<DirectMessageScreen> {
  final _messageController = TextEditingController();

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      widget.thread.messages.add(
        DirectMessageItem(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          senderName: AuthService.currentUserName ?? 'You',
          senderAvatar: ProfileHeaderCard.savedAvatar,
          timestamp: formatCommunityNow(),
          dateGroup: 'Today',
          text: text,
          isMe: true,
        ),
      );
      _messageController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CommunityDmChatView(
          thread: widget.thread,
          messageController: _messageController,
          onBack: () => Navigator.pop(context),
          onSend: _sendMessage,
        ),
      ),
    );
  }
}