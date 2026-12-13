import 'package:flutter/material.dart';
import 'auth_controller.dart';
import 'tournament_controller.dart';

class CreateTournamentController extends ChangeNotifier {
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final locationController = TextEditingController();
  final descriptionController = TextEditingController();

  int selectedGameId = 1;
  double maxSlots = 8;
  bool isPrivate = false;
  DateTime startTime = DateTime.now().add(const Duration(hours: 1));
  bool isLoading = false;

  void setGameId(int v) {
    selectedGameId = v;
    notifyListeners();
  }

  void setMaxSlots(double v) {
    maxSlots = v;
    notifyListeners();
  }

  void setPrivate(bool v) {
    isPrivate = v;
    notifyListeners();
  }

  void setStartTime(DateTime v) {
    startTime = v;
    notifyListeners();
  }

  Future<({bool success, String? error, bool isSessionError})> submit() async {
    if (!formKey.currentState!.validate()) {
      return (success: false, error: null, isSessionError: false);
    }
    final organizerId = AuthController.currentUserId;
    if (organizerId == null) {
      return (
        success: false,
        error: 'Error: No active session found. Please log in again.',
        isSessionError: true,
      );
    }

    isLoading = true;
    notifyListeners();
    final desc = descriptionController.text.trim();
    final res = await TournamentController.createCasualTournament(
      organizerId: organizerId,
      gameId: selectedGameId,
      title: titleController.text.trim(),
      description: desc.isEmpty ? null : desc,
      locationName: locationController.text.trim(),
      startTime: startTime.toIso8601String(),
      maxSlots: maxSlots.toInt(),
      isPrivate: isPrivate,
    );
    isLoading = false;
    notifyListeners();

    // Mostra a mensagem do servidor (ex.: "A data de início não pode estar no passado.")
    return (
      success: res.success,
      error: res.success ? null : (res.message ?? 'Failed to create tournament. Try again.'),
      isSessionError: false,
    );
  }

  @override
  void dispose() {
    titleController.dispose();
    locationController.dispose();
    descriptionController.dispose();
    super.dispose();
  }
}
