// Vista de chat de um canal: cabeçalho, pesquisa, lista de mensagens e caixa de texto.
// Usada pela comunidade do jogador e pela da loja.
import 'package:flutter/material.dart';
import '../../../models/store/store_community_models.dart';
import '../../store/community/store_chat_header.dart';
import '../../store/community/store_message_input_bar.dart';
import 'community_channel_messages_list.dart';
import 'community_channel_search_bar.dart';

class CommunityChannelChatView extends StatefulWidget {
  final CommunityChannel channel;
  final int memberCount;
  final List<CommunityMessage> messages;
  final TextEditingController messageController;
  final VoidCallback onBackToChannels;
  final VoidCallback onChannelDetailsTap;
  final VoidCallback onSend;

  const CommunityChannelChatView({
    super.key,
    required this.channel,
    required this.memberCount,
    required this.messages,
    required this.messageController,
    required this.onBackToChannels,
    required this.onChannelDetailsTap,
    required this.onSend,
  });

  @override
  State<CommunityChannelChatView> createState() => _CommunityChannelChatViewState();
}

class _CommunityChannelChatViewState extends State<CommunityChannelChatView> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _isSearching = false;

  @override
  void didUpdateWidget(covariant CommunityChannelChatView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.channel.id != widget.channel.id) {
      _isSearching = false;
      _searchCtrl.clear();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<CommunityMessage> get _visibleMessages {
    final query = _searchCtrl.text.trim().toLowerCase();
    return widget.messages.where((m) {
      if (m.channelId != widget.channel.id) return false;
      if (!_isSearching || query.isEmpty) return true;
      return m.text.toLowerCase().contains(query) || m.author.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          StoreChatHeader(
            channel: widget.channel,
            memberCount: widget.memberCount,
            isSearching: _isSearching,
            onBackToChannels: widget.onBackToChannels,
            onChannelDetailsTap: widget.onChannelDetailsTap,
            onToggleSearch: () => setState(() {
              _isSearching = !_isSearching;
              if (!_isSearching) _searchCtrl.clear();
            }),
          ),
          if (_isSearching)
            CommunityChannelSearchBar(
              controller: _searchCtrl,
              channelName: widget.channel.name,
              onChanged: (_) => setState(() {}),
            ),
          Expanded(
            child: CommunityChannelMessagesList(
              channelName: widget.channel.name,
              messages: _visibleMessages,
            ),
          ),
          StoreMessageInputBar(
            controller: widget.messageController,
            currentChannel: widget.channel.name,
            onSend: widget.onSend,
          ),
        ],
      );
}
