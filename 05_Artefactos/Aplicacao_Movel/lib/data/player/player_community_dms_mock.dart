// Conversas fictícias usadas pelo DmThreadService como ponto de partida local.
import '../../models/player/player_community_models.dart';
import '../../theme/app_colors.dart';
import 'player_community_dms_extra_mock.dart';

class PlayerCommunityDmsMock {
  static List<DirectMessageThread> buildDmThreads() {
    return [
      DirectMessageThread(
        id: 'dm_maya',
        playerName: 'Maya Chen',
        username: 'mayacards',
        avatarUrl: 'https://i.pravatar.cc/150?img=47',
        statusColor: AppColors.statusAvailable,
        statusLabel: 'Available to Play',
        favoriteGame: 'Pokémon',
        lastTime: '5m',
        unreadCount: 1,
        messages: [
          const DirectMessageItem(
            id: 'd1',
            senderName: 'Maya Chen',
            senderAvatar: 'https://i.pravatar.cc/150?img=47',
            timestamp: 'Today at 7:42 PM',
            dateGroup: 'Today',
            text: 'Hey! Still down for Commander at Mana Vault later?',
          ),
          const DirectMessageItem(
            id: 'd2',
            senderName: 'You',
            senderAvatar: 'https://i.pravatar.cc/150?img=60',
            timestamp: 'Today at 7:45 PM',
            dateGroup: 'Today',
            text: 'For sure, heading there around 8.',
            isMe: true,
          ),
          const DirectMessageItem(
            id: 'd3',
            senderName: 'Maya Chen',
            senderAvatar: 'https://i.pravatar.cc/150?img=47',
            timestamp: 'Today at 7:46 PM',
            dateGroup: 'Today',
            text: 'Nice! I saved a seat at table 4.',
          ),
        ],
      ),
      DirectMessageThread(
        id: 'dm_eli',
        playerName: 'Eli Rivera',
        username: 'elirivera',
        avatarUrl: 'https://i.pravatar.cc/150?img=12',
        statusColor: AppColors.statusAvailable,
        statusLabel: 'Available to Play',
        favoriteGame: 'Magic',
        lastTime: '1h',
        messages: [
          const DirectMessageItem(
            id: 'd4',
            senderName: 'Eli Rivera',
            senderAvatar: 'https://i.pravatar.cc/150?img=12',
            timestamp: 'Today at 6:15 PM',
            dateGroup: 'Today',
            text: 'GGs earlier! Let me know when you want a rematch.',
          ),
        ],
      ),
      ...PlayerCommunityDmsExtraMock.build(),
    ];
  }
}
