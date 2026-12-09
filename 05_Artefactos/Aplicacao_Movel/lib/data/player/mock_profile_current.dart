import '../../models/player/player_profile_data.dart';
import '../../theme/app_colors.dart';

const PlayerProfileData kMockCurrentUserFallback = PlayerProfileData(
  key: 'current',
  name: 'Player',
  username: 'player',
  avatarUrl: 'https://i.pravatar.cc/150?img=47',
  statusLabel: 'Available to Play',
  statusColor: AppColors.statusAvailable,
  bio: '',
  followers: 128,
  following: 94,
  favoriteGameIds: {'pokemon', 'magic', 'one_piece', 'yugioh'},
  weeklyMatches: 11,
  winRate: 73,
  matches: [
    PlayerMatchData(
      isWin: true,
      opponent: 'vs. Eli R.',
      gameFormat: 'Magic Â· Commander',
      score: '2â€“1',
      dateLabel: 'Today',
    ),
    PlayerMatchData(
      isWin: false,
      opponent: 'vs. Nico S.',
      gameFormat: 'PokÃ©mon Â· Standard',
      score: '1â€“2',
      dateLabel: 'Wed',
    ),
    PlayerMatchData(
      isWin: true,
      opponent: 'vs. Avery K.',
      gameFormat: 'One Piece Â· Constructed',
      score: '2â€“0',
      dateLabel: 'Mon',
    ),
  ],
  rating: 4.9,
  ratingCount: 12,
  reviews: [
    PlayerReviewData(
      reviewerKey: 'eli',
      rating: 5,
      review: 'Great opponent. Friendly and fair throughout the match.',
    ),
    PlayerReviewData(
      reviewerKey: 'nico',
      rating: 5,
      review: 'Very respectful player and easy to arrange a match with.',
    ),
    PlayerReviewData(
      reviewerKey: 'avery',
      rating: 4,
      review: 'Good match and great sportsmanship.',
    ),
  ],
  tournaments: [
    PlayerTournamentData(
      title: 'Friday Night Commander',
      game: 'Magic',
      date: 'Nov 8',
      result: '3rd',
      color: AppColors.magicOrange,
    ),
    PlayerTournamentData(
      title: 'Store League',
      game: 'PokÃ©mon',
      date: 'Oct 26',
      result: '5th',
      color: AppColors.pokemonGold,
    ),
  ],
);
