import '../models/nearby_player_model.dart';

/// Dados fictícios dos ecrãs de demonstração do tutorial (os mesmos que a app
/// usa enquanto não há servidor), para o tutorial funcionar sem sessão.

/// Jogadores da folha "Nearby Players" do Discover.
const List<NearbyPlayerModel> tutorialNearbyPlayers = [
  NearbyPlayerModel(
    id: '1',
    name: 'MikaCards',
    avatarUrl: 'https://i.pravatar.cc/150?img=47',
    distanceMeters: 300,
    isReady: true,
    game: 'pokemon',
  ),
  NearbyPlayerModel(
    id: '2',
    name: 'DragonTamer',
    avatarUrl: 'https://i.pravatar.cc/150?img=12',
    distanceMeters: 450,
    isReady: true,
    game: 'magic',
  ),
  NearbyPlayerModel(
    id: '3',
    name: 'LunaDeck',
    avatarUrl: 'https://i.pravatar.cc/150?img=32',
    distanceMeters: 620,
    isReady: false,
    game: 'pokemon',
  ),
  NearbyPlayerModel(
    id: '4',
    name: 'ShadowDuelist',
    avatarUrl: 'https://i.pravatar.cc/150?img=15',
    distanceMeters: 880,
    isReady: true,
    game: 'yugioh',
  ),
  NearbyPlayerModel(
    id: '5',
    name: 'PikaMaster',
    avatarUrl: 'https://i.pravatar.cc/150?img=5',
    distanceMeters: 1200,
    isReady: false,
    game: 'pokemon',
  ),
  NearbyPlayerModel(
    id: '6',
    name: 'ManaBurn',
    avatarUrl: 'https://i.pravatar.cc/150?img=68',
    distanceMeters: 1500,
    isReady: true,
    game: 'magic',
  ),
  NearbyPlayerModel(
    id: '7',
    name: 'CardNinja',
    avatarUrl: 'https://i.pravatar.cc/150?img=22',
    distanceMeters: 2100,
    isReady: true,
    game: 'yugioh',
  ),
  NearbyPlayerModel(
    id: '8',
    name: 'FoilHunter',
    avatarUrl: 'https://i.pravatar.cc/150?img=53',
    distanceMeters: 2800,
    isReady: false,
    game: 'magic',
  ),
  NearbyPlayerModel(
    id: '9',
    name: 'TrainerRed',
    avatarUrl: 'https://i.pravatar.cc/150?img=60',
    distanceMeters: 3400,
    isReady: true,
    game: 'pokemon',
  ),
];

/// Torneios da lista do Events, no mesmo formato JSON que a API devolve.
/// As datas são relativas a hoje para nunca ficarem no passado.
List<Map<String, dynamic>> buildTutorialTournaments() {
  final now = DateTime.now();
  String at(int days, int hour) =>
      DateTime(now.year, now.month, now.day + days, hour).toIso8601String();

  return [
    {
      'title': 'Friday Night Magic',
      'game_id': 1,
      'game_name': 'Magic: The Gathering',
      'organizer_name': 'Arena TCG Lisboa',
      'location_name': 'Arena TCG Lisboa',
      'max_slots': 16,
      'is_private': 0,
      'start_time': at(2, 19),
    },
    {
      'title': 'Pokémon Park Training',
      'game_id': 2,
      'game_name': 'Pokémon',
      'organizer_name': 'Maria Santos',
      'location_name': 'Jardim da Estrela',
      'max_slots': 8,
      'is_private': 0,
      'start_time': at(3, 16),
    },
    {
      'title': 'Pokémon December League',
      'game_id': 2,
      'game_name': 'Pokémon',
      'organizer_name': 'Arena TCG Lisboa',
      'location_name': 'Arena TCG Lisboa',
      'max_slots': 24,
      'is_private': 0,
      'start_time': at(4, 15),
    },
  ];
}
