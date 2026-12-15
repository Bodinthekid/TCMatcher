// Ações do modal de detalhes de um torneio: inscrever-se, editar, terminar
// (com classificações) e apagar. Chama o TournamentController (API /api/tournaments).
import 'package:flutter/material.dart';
import '../../services/shared/auth_services.dart';
import 'tournament_controller.dart';

class TournamentDetailsController extends ChangeNotifier {
  final dynamic tournament;
  final int currentUserId;
  final TextEditingController titleController;
  final TextEditingController locationController;
  final TextEditingController descriptionController;

  bool isEditing = false;
  bool isLoading = false;
  late bool isFinished;

  TournamentDetailsController({
    required this.tournament,
    required this.currentUserId,
  })  : titleController = TextEditingController(text: tournament['title'] ?? ''),
        locationController =
            TextEditingController(text: tournament['location_name'] ?? ''),
        descriptionController =
            TextEditingController(text: tournament['description'] ?? ''),
        isFinished =
            (tournament['status'] ?? 'OPEN').toString().toUpperCase() ==
                'FINISHED';

  bool get isCreator =>
      tournament['organizer_id']?.toString() == currentUserId.toString();

  /// Lojas organizam, não jogam: só contas de jogador se inscrevem.
  bool get isStoreAccount => (AuthService.currentAccountType ?? '').toUpperCase() == 'STORE';

  bool get hasStarted {
    final start = DateTime.tryParse('${tournament['start_time'] ?? ''}');
    return start != null && !start.toLocal().isAfter(DateTime.now());
  }

  /// Pode inscrever-se: jogador (incluindo quem criou), antes de começar.
  bool get canJoin => !isFinished && !isStoreAccount && !hasStarted;

  /// Já inscrito, segundo a lista de participantes carregada.
  bool isRegisteredIn(List<Map<String, dynamic>> participants) =>
      tournament['is_registered'] == true ||
      participants.any((p) => p['user_id']?.toString() == currentUserId.toString());

  void setEditing(bool value) {
    isEditing = value;
    notifyListeners();
  }

  Future<TournamentActionResult> joinTournament() async {
    if (isFinished) return (success: false, message: 'This tournament has already finished.');
    isLoading = true;
    notifyListeners();
    final res = await TournamentController.joinTournament(tournament['id']);
    isLoading = false;
    notifyListeners();
    return res;
  }

  Future<TournamentActionResult> saveChanges() async {
    isLoading = true;
    notifyListeners();
    final res = await TournamentController.updateTournament(
      tournamentId: tournament['id'],
      title: titleController.text.trim(),
      description: descriptionController.text.trim(),
      locationName: locationController.text.trim(),
    );
    isLoading = false;
    if (res.success) isEditing = false;
    notifyListeners();
    return res;
  }

  Future<({bool success, String? message})> finishTournament(
    List<Map<String, dynamic>> placements,
  ) async {
    isLoading = true;
    notifyListeners();
    final res = await TournamentController.finishTournament(
      tournamentId: tournament['id'],
      placements: placements,
    );
    isLoading = false;
    if (res.success) isFinished = true;
    notifyListeners();
    return res;
  }

  Future<TournamentActionResult> deleteTournament() =>
      TournamentController.deleteTournament(tournament['id']);

  @override
  void dispose() {
    titleController.dispose();
    locationController.dispose();
    descriptionController.dispose();
    super.dispose();
  }
}
