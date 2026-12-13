// Formulário para criar um torneio. Jogadores criam torneios casuais; lojas criam
// torneios oficiais no local da loja (POST /api/tournaments).
import 'package:flutter/material.dart';
import '../../controllers/shared/create_tournament_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shared/events/casual_tournament_fields.dart';
import '../../widgets/shared/events/tournament_form_helpers.dart';
import '../../widgets/shared/events/tournament_modal_header.dart';

class CreateCasualTournamentScreen extends StatefulWidget {
  const CreateCasualTournamentScreen({super.key});

  @override
  State<CreateCasualTournamentScreen> createState() => _CreateCasualTournamentScreenState();
}

class _CreateCasualTournamentScreenState extends State<CreateCasualTournamentScreen> {
  final _controller = CreateTournamentController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _selectStartTime() async {
    final picked = await pickTournamentDateTime(context, _controller.startTime);
    if (picked != null && mounted) _controller.setStartTime(picked);
  }

  Future<void> _submit() async {
    final res = await _controller.submit();
    if (!mounted) return;
    if (res.success) return Navigator.pop(context, true);
    if (res.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error!), backgroundColor: res.isSessionError ? Colors.red : null),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) => Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _controller.formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                TournamentModalHeader(
                  title: _controller.isStore ? 'Create Store Tournament' : 'Create Casual Tournament',
                  onClose: () => Navigator.pop(context),
                ),
                const SizedBox(height: 16),
                CasualTournamentFields(
                  titleController: _controller.titleController,
                  locationController: _controller.locationController,
                  descriptionController: _controller.descriptionController,
                  selectedGameId: _controller.selectedGameId,
                  maxSlots: _controller.maxSlots,
                  isPrivate: _controller.isPrivate,
                  startTime: _controller.startTime,
                  onGameChanged: _controller.setGameId,
                  onMaxSlotsChanged: _controller.setMaxSlots,
                  onPrivateChanged: _controller.setPrivate,
                  onSelectStartTime: _selectStartTime,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryPurple,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _controller.isLoading ? null : _submit,
                    child: _controller.isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'Create Event',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
