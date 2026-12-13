// Perfil fictício de exemplo (protótipo). Exportado por mock_profiles_group_*.
import '../../models/player/player_profile_data.dart';
import '../../theme/app_colors.dart';

const PlayerProfileData kMockNicoProfile = PlayerProfileData(
  key: 'nico',
  name: 'Nico Santos',
  username: 'nicosantos',
  avatarUrl: 'https://i.pravatar.cc/150?img=5',
  statusLabel: 'Offline',
  statusColor: AppColors.statusOffline,
  bio: 'Collector first, player second. Pokémon and Yu-Gi-Oh! on weekends.',
  followers: 64,
  following: 151,
  favoriteGameIds: {'pokemon', 'yugioh'},
  weeklyMatches: 2,
  winRate: 50,
  matches: [
    PlayerMatchData(
      isWin: true,
      opponent: 'vs. Jordan B.',
      gameFormat: 'Yu-Gi-Oh! · Advanced',
      score: '2–1',
      dateLabel: 'Sat',
    ),
    PlayerMatchData(
      isWin: false,
      opponent: 'vs. Maya C.',
      gameFormat: 'Pokémon · Standard',
      score: '1–2',
      dateLabel: 'Thu',
    ),
  ],
  rating: 4.2,
  ratingCount: 5,
  reviews: [
    PlayerReviewData(
      reviewerKey: 'jordan',
      rating: 4,
      review: 'Relaxed player and fun to play against.',
    ),
    PlayerReviewData(
      reviewerKey: 'avery',
      rating: 4,
      review: 'Good sportsmanship and very chill games.',
    ),
  ],
  tournaments: [],
);
