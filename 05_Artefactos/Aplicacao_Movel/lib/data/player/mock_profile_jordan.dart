// Perfil fictício de exemplo (protótipo). Exportado por mock_profiles_group_*.
import '../../models/player/player_profile_data.dart';
import '../../theme/app_colors.dart';

const PlayerProfileData kMockJordanProfile = PlayerProfileData(
  key: 'jordan',
  name: 'Jordan Brooks',
  username: 'sideboardj',
  avatarUrl: 'https://i.pravatar.cc/150?img=11',
  statusLabel: 'Online',
  statusColor: AppColors.statusOnline,
  bio: 'Casual locals regular. Mostly One Piece and Yu-Gi-Oh!. Happy to teach new players.',
  followers: 87,
  following: 203,
  favoriteGameIds: {'one_piece', 'yugioh'},
  weeklyMatches: 4,
  winRate: 50,
  matches: [
    PlayerMatchData(
      isWin: true,
      opponent: 'vs. Maya C.',
      gameFormat: 'One Piece · Constructed',
      score: '2–1',
      dateLabel: 'Fri',
    ),
    PlayerMatchData(
      isWin: false,
      opponent: 'vs. Avery K.',
      gameFormat: 'Yu-Gi-Oh! · Advanced',
      score: '0–2',
      dateLabel: 'Wed',
    ),
    PlayerMatchData(
      isWin: false,
      opponent: 'vs. Nico S.',
      gameFormat: 'Yu-Gi-Oh! · Advanced',
      score: '1–2',
      dateLabel: 'Mon',
    ),
  ],
  rating: 4.6,
  ratingCount: 8,
  reviews: [
    PlayerReviewData(
      reviewerKey: 'maya',
      rating: 5,
      review: 'Very welcoming player. Great for casual matches.',
    ),
    PlayerReviewData(
      reviewerKey: 'nico',
      rating: 4,
      review: 'Easy to organise games with and always on time.',
    ),
  ],
  tournaments: [
    PlayerTournamentData(
      title: 'One Piece Store Tournament',
      game: 'One Piece',
      date: 'Oct 30',
      result: '7th',
      color: AppColors.onePieceBlue,
    ),
  ],
);
