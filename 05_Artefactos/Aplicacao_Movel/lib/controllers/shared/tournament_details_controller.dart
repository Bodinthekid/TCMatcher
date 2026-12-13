import 'package:flutter/material.dart';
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

  void setEditing(bool value) {
    isEditing = value;
    notifyListeners();
  }

  Future<bool> joinTournament() async {
    if (isFinished) return false;
    isLoading = true;
    notifyListeners();
    final ok = await TournamentController.joinTournament(
      tournament['id'],
      currentUserId,
    );
    isLoading = false;
    notifyListeners();
    return ok;
  }

  Future<bool> saveChanges() async {
    isLoading = true;
    notifyListeners();
    final ok = await TournamentController.updateTournament(
      tournamentId: tournament['id'],
      title: titleController.text.trim(),
      description: descriptionController.text.trim(),
      locationName: locationController.text.trim(),
    );
    isLoading = false;
    if (ok) isEditing = false;
    notifyListeners();
    return ok;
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

  Future<bool> deleteTournament() =>
      TournamentController.deleteTournament(tournament['id']);

  @override
  void dispose() {
    titleController.dispose();
    locationController.dispose();
    descriptionController.dispose();
    super.dispose();
  }
}
