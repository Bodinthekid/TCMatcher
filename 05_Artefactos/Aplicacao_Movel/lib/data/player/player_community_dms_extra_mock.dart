// Conversas fictícias (mock) do protótipo inicial. Já não são usadas pela app.
import '../../models/player/player_community_models.dart';
import '../../theme/app_colors.dart';

class PlayerCommunityDmsExtraMock {
  static List<DirectMessageThread> build() {
    return [
      DirectMessageThread(
        id: 'dm_jordan',
        playerName: 'Jordan Brooks',
        username: 'sideboardj',
        avatarUrl: 'https://i.pravatar.cc/150?img=11',
        statusColor: AppColors.statusOnline,
        statusLabel: 'Online',
        favoriteGame: 'One Piece',
        lastTime: 'Yesterday',
        messages: [
          const DirectMessageItem(
            id: 'd5',
            senderName: 'Jordan Brooks',
            senderAvatar: 'https://i.pravatar.cc/150?img=11',
            timestamp: 'Yesterday at 9:10 PM',
            dateGroup: 'Yesterday',
            text: 'Brought my trade binder if you still need those staples.',
          ),
        ],
      ),
      DirectMessageThread(
        id: 'dm_avery',
        playerName: 'Avery Kim',
        username: 'averykim',
        avatarUrl: 'https://i.pravatar.cc/150?img=33',
        statusColor: AppColors.statusOnline,
        statusLabel: 'Online',
        favoriteGame: 'Yu-Gi-Oh!',
        lastTime: '2d',
        messages: [
          const DirectMessageItem(
            id: 'd6',
            senderName: 'Avery Kim',
            senderAvatar: 'https://i.pravatar.cc/150?img=33',
            timestamp: '2 days ago',
            dateGroup: 'Earlier',
            text: 'Are you entering Saturday locals at Mercadia?',
          ),
        ],
      ),
      DirectMessageThread(
        id: 'dm_nico',
        playerName: 'Nico Santos',
        username: 'nicosantos',
        avatarUrl: 'https://i.pravatar.cc/150?img=5',
        statusColor: AppColors.statusOffline,
        statusLabel: 'Offline',
        favoriteGame: 'Pokémon',
        lastTime: '4d',
        messages: [
          const DirectMessageItem(
            id: 'd7',
            senderName: 'Nico Santos',
            senderAvatar: 'https://i.pravatar.cc/150?img=5',
            timestamp: '4 days ago',
            dateGroup: 'Earlier',
            text: 'Thanks for the trade!',
          ),
        ],
      ),
    ];
  }
}
