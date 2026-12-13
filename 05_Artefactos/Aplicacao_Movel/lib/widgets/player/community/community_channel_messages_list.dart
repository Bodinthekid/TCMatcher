// Lista das mensagens de um canal, agrupadas por dia.
import 'package:flutter/material.dart';
import '../../../models/store/store_community_models.dart';
import '../../../theme/app_colors.dart';
import '../../store/community/store_message_tile.dart';
import 'community_date_divider.dart';

class CommunityChannelMessagesList extends StatelessWidget {
  final String channelName;
  final List<CommunityMessage> messages;

  const CommunityChannelMessagesList({
    super.key,
    required this.channelName,
    required this.messages,
  });

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No messages in #$channelName yet.',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: messages.length,
      itemBuilder: (_, i) => Column(
        children: [
          if (i == 0 || messages[i - 1].dateGroup != messages[i].dateGroup)
            CommunityDateDivider(label: messages[i].dateGroup),
          StoreMessageTile(message: messages[i]),
        ],
      ),
    );
  }
}
