import 'package:flutter/material.dart';
import '../../../controllers/shared/tournament_details_controller.dart';
import 'tournament_delete_dialog.dart';
import 'tournament_details_body.dart';
import 'tournament_edit_form.dart';
import 'tournament_modal_header.dart';

class TournamentDetailsModal extends StatefulWidget {
  final dynamic tournament;
  final int currentUserId;
  final VoidCallback onChanged;

  const TournamentDetailsModal({
    super.key, required this.tournament, required this.currentUserId, required this.onChanged,
  });

  @override
  State<TournamentDetailsModal> createState() => _TournamentDetailsModalState();
}

class _TournamentDetailsModalState extends State<TournamentDetailsModal> {
  late final _controller = TournamentDetailsController(
    tournament: widget.tournament, currentUserId: widget.currentUserId,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showSnack(String msg, {Color? bg}) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: bg));

  Future<void> _join() async {
    final ok = await _controller.joinTournament();
    if (!mounted) return;
    Navigator.pop(context);
    _showSnack(
      ok ? 'Successfully joined the tournament!' : 'You are already registered for this tournament.',
      bg: ok ? Colors.green : Colors.orangeAccent,
    );
    if (ok) widget.onChanged();
  }

  Future<void> _save() async {
    final ok = await _controller.saveChanges();
    if (!mounted) return;
    if (ok) widget.onChanged();
    _showSnack(ok ? 'Tournament updated successfully!' : 'Failed to update tournament.');
  }

  Future<void> _delete() async {
    if (!await showDeleteTournamentDialog(context) || !mounted) return;
    Navigator.pop(context);
    if (await _controller.deleteTournament()) widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final gameName = (widget.tournament['game_name'] ?? 'TCG').toString();
    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) => Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              TournamentModalHeader(badgeLabel: gameName, onClose: () => Navigator.pop(context)),
              const SizedBox(height: 10),
              if (_controller.isCreator && _controller.isEditing)
                TournamentEditForm(
                  titleController: _controller.titleController,
                  locationController: _controller.locationController,
                  descriptionController: _controller.descriptionController,
                  isLoading: _controller.isLoading,
                  onCancel: () => _controller.setEditing(false),
                  onSave: _save,
                )
              else
                TournamentDetailsBody(
                  tournament: widget.tournament,
                  isCreator: _controller.isCreator,
                  isLoading: _controller.isLoading,
                  onEditTap: () => _controller.setEditing(true),
                  onDeleteTap: _delete,
                  onJoinTap: _join,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
