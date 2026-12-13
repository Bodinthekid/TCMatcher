// Perfil fictício do utilizador atual, usado como reserva quando o servidor ainda
// não respondeu.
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
      gameFormat: 'Magic · Commander',
      score: '2–1',
      dateLabel: 'Today',
    ),
    PlayerMatchData(
      isWin: false,
      opponent: 'vs. Nico S.',
      gameFormat: 'Pokémon · Standard',
      score: '1–2',
      dateLabel: 'Wed',
    ),
    PlayerMatchData(
      isWin: true,
      opponent: 'vs. Avery K.',
      gameFormat: 'One Piece · Constructed',
      score: '2–0',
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
      game: 'Pokémon',
      date: 'Oct 26',
      result: '5th',
      color: AppColors.pokemonGold,
    ),
  ],
);
