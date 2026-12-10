import '../../models/player/nearby_player_model.dart';

/// Fonte de dados mock desativada para garantir que apenas jogadores reais
/// vindos de `GET /api/players/nearby` sejam exibidos na aplicação.
class NearbyPlayersMock {
  static const List<NearbyPlayerModel> players = [];
}