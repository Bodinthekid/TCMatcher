import 'package:flutter/material.dart';
import '../../services/shared/auth_services.dart';
import '../../services/store/store_service.dart';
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

  /// Contas de loja criam torneios OFICIAIS (type_id 1) no local da loja.
  final bool isStore = AuthService.currentAccountType == 'STORE';
  double? _storeLat;
  double? _storeLon;

  CreateTournamentController() {
    if (isStore) _prefillFromStore();
  }

  Future<void> _prefillFromStore() async {
    try {
      final store = await StoreService.fetchMyStore();
      _storeLat = store.latitude;
      _storeLon = store.longitude;
      if (locationController.text.trim().isEmpty) {
        final address = store.address.trim();
        locationController.text =
            address.isEmpty ? store.name : '${store.name} — $address';
      }
      if (!_disposed) notifyListeners();
    } catch (_) {
      // Sem perfil da loja: o utilizador escreve o local à mão.
    }
  }

  bool _disposed = false;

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
      typeId: isStore ? 1 : 2,
      latitude: isStore ? _storeLat : null,
      longitude: isStore ? _storeLon : null,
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
    _disposed = true;
    titleController.dispose();
    locationController.dispose();
    descriptionController.dispose();
    super.dispose();
  }
}
