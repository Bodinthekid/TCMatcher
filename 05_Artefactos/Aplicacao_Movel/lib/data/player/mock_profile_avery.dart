// Perfil fictício de exemplo (protótipo). Exportado por mock_profiles_group_*.
import '../../models/player/player_profile_data.dart';
import '../../theme/app_colors.dart';

const PlayerProfileData kMockAveryProfile = PlayerProfileData(
  key: 'avery',
  name: 'Avery Kim',
  username: 'averykim',
  avatarUrl: 'https://i.pravatar.cc/150?img=33',
  statusLabel: 'Online',
  statusColor: AppColors.statusOnline,
  bio: 'One Piece specialist who also plays Magic and Yu-Gi-Oh!. Usually at locals every week.',
  followers: 196,
  following: 134,
  favoriteGameIds: {'one_piece', 'magic', 'yugioh'},
  weeklyMatches: 7,
  winRate: 71,
  matches: [
    PlayerMatchData(
      isWin: true,
      opponent: 'vs. Jordan B.',
      gameFormat: 'Yu-Gi-Oh! · Advanced',
      score: '2–0',
      dateLabel: 'Today',
    ),
    PlayerMatchData(
      isWin: false,
      opponent: 'vs. Eli R.',
      gameFormat: 'Magic · Modern',
      score: '0–2',
      dateLabel: 'Fri',
    ),
    PlayerMatchData(
      isWin: true,
      opponent: 'vs. Nico S.',
      gameFormat: 'One Piece · Constructed',
      score: '2–1',
      dateLabel: 'Tue',
    ),
  ],
  rating: 4.7,
  ratingCount: 13,
  reviews: [
    PlayerReviewData(
      reviewerKey: 'eli',
      rating: 5,
      review: 'Strong player with excellent game knowledge.',
    ),
    PlayerReviewData(
      reviewerKey: 'nico',
      rating: 4,
      review: 'Friendly and always willing to play another round.',
    ),
  ],
  tournaments: [
    PlayerTournamentData(
      title: 'One Piece Championship',
      game: 'One Piece',
      date: 'Nov 5',
      result: '3rd',
      color: AppColors.onePieceBlue,
    ),
    PlayerTournamentData(
      title: 'Yu-Gi-Oh! Locals',
      game: 'Yu-Gi-Oh!',
      date: 'Oct 21',
      result: '4th',
      color: AppColors.yugiohPurple,
    ),
  ],
);
