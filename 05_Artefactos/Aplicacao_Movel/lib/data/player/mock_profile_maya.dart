import '../../models/player/player_profile_data.dart';
import '../../theme/app_colors.dart';

const PlayerProfileData kMockMayaProfile = PlayerProfileData(
  key: 'maya',
  name: 'Maya Chen',
  username: 'mayacards',
  avatarUrl: 'https://i.pravatar.cc/150?img=47',
  statusLabel: 'Available to Play',
  statusColor: AppColors.statusAvailable,
  bio: 'Competitive PokÃ©mon player and Commander fan. Usually playing after classes.',
  followers: 342,
  following: 118,
  favoriteGameIds: {'pokemon', 'magic'},
  weeklyMatches: 9,
  winRate: 78,
  matches: [
    PlayerMatchData(
      isWin: true,
      opponent: 'vs. Eli R.',
      gameFormat: 'PokÃ©mon Â· Standard',
      score: '2â€“0',
      dateLabel: 'Today',
    ),
    PlayerMatchData(
      isWin: true,
      opponent: 'vs. Nico S.',
      gameFormat: 'PokÃ©mon Â· Standard',
      score: '2â€“1',
      dateLabel: 'Thu',
    ),
    PlayerMatchData(
      isWin: false,
      opponent: 'vs. Jordan B.',
      gameFormat: 'Magic Â· Commander',
      score: '1â€“2',
      dateLabel: 'Tue',
    ),
  ],
  rating: 4.8,
  ratingCount: 19,
  reviews: [
    PlayerReviewData(
      reviewerKey: 'eli',
      rating: 5,
      review: 'Very competitive but always friendly. Great games.',
    ),
    PlayerReviewData(
      reviewerKey: 'avery',
      rating: 4,
      review: 'Really good PokÃ©mon player and very fair opponent.',
    ),
  ],
  tournaments: [
    PlayerTournamentData(
      title: 'PokÃ©mon League Cup',
      game: 'PokÃ©mon',
      date: 'Nov 8',
      result: '2nd',
      color: AppColors.pokemonGold,
    ),
    PlayerTournamentData(
      title: 'Regional Qualifier',
      game: 'PokÃ©mon',
      date: 'Oct 18',
      result: 'Top 8',
      color: AppColors.pokemonGold,
    ),
  ],
);
