import 'dart:async';

import 'package:flutter/material.dart';
import '../../../controllers/shared/tournament_controller.dart';
import '../../../controllers/shared/tournament_details_controller.dart';
import '../../../screens/player/profile_screen.dart';
import '../../../theme/app_colors.dart';
import 'finish_tournament_sheet.dart';
import 'tournament_delete_dialog.dart';
import 'tournament_details_body.dart';
import 'tournament_edit_form.dart';
import 'tournament_modal_header.dart';

class TournamentDetailsModal extends StatefulWidget {
  final dynamic tournament;
  final int currentUserId;
  final VoidCallback onChanged;
  final void Function(Map<String, dynamic> participant)? onParticipantTap;

  const TournamentDetailsModal({
    super.key,
    required this.tournament,
    required this.currentUserId,
    required this.onChanged,
    this.onParticipantTap,
  });

  @override
  State<TournamentDetailsModal> createState() => _TournamentDetailsModalState();
}

class _TournamentDetailsModalState extends State<TournamentDetailsModal> {
  late final _controller = TournamentDetailsController(
    tournament: widget.tournament,
    currentUserId: widget.currentUserId,
  );

  List<Map<String, dynamic>> _participants = [];
  bool _isLoadingParticipants = false;

  int? get _tournamentId {
    final rawId = widget.tournament is Map
        ? (widget.tournament['id'] ?? widget.tournament['tournament_id'])
        : null;
    if (rawId is int) return rawId;
    return int.tryParse(rawId?.toString() ?? '');
  }

  @override
  void initState() {
    super.initState();
    unawaited(_loadParticipants());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadParticipants() async {
    final id = _tournamentId;
    if (id == null) return;

    setState(() => _isLoadingParticipants = true);
    final list = await TournamentController.getTournamentParticipants(id);
    if (!mounted) return;
    setState(() {
      _participants = list;
      _isLoadingParticipants = false;
    });
  }

  void _openPlayerProfile(Map<String, dynamic> participant) {
    if (widget.onParticipantTap != null) {
      widget.onParticipantTap!(participant);
      return;
    }

    final rawId = participant['user_id'] ??
        participant['id'] ??
        participant['player_id'];
    final playerId = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');

    if (playerId == null || playerId <= 0) {
      _showSnack('Could not identify the player.');
      return;
    }

    final name =
        (participant['name'] ?? participant['username'] ?? 'Player').toString();
    final username = participant['username']?.toString().trim();
    final avatarUrl = participant['avatar_url']?.toString().trim() ?? '';
    final levelCode = participant['experience_level_code']?.toString().trim();

    final hasAvatar =
        avatarUrl.startsWith('http://') || avatarUrl.startsWith('https://');
    final resolvedAvatar = hasAvatar
        ? avatarUrl
        : 'https://ui-avatars.com/api/?name=${Uri.encodeComponent(name)}';

    final formattedHandle = (username != null && username.isNotEmpty)
        ? (username.startsWith('@') ? username : '@$username')
        : null;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          userId: playerId,
          name: name,
          handleAndLocation: formattedHandle,
          avatarUrl: resolvedAvatar,
          statusLabel: (levelCode != null && levelCode.isNotEmpty)
              ? levelCode
              : 'Player',
          showBackButton: true,
        ),
      ),
    );
  }

  void _showSnack(String msg, {Color? bg}) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: bg),
      );

  Future<void> _join() async {
    final res = await _controller.joinTournament();
    if (!mounted) return;
    final ok = res.success;
    // Quem criou fica no modal para se ver na lista de participantes
    if (!_controller.isCreator || !ok) Navigator.pop(context);
    // Mensagem real do servidor (já inscrito, sem vagas, já começou, ...)
    _showSnack(
      res.message ?? (ok ? 'Successfully joined the tournament!' : 'Could not join the tournament.'),
      bg: ok ? Colors.green : Colors.orangeAccent,
    );
    if (ok) {
      unawaited(_loadParticipants());
      widget.onChanged();
    }
  }

  Future<void> _finish() async {
    final placements = await showFinishTournamentSheet(
      context: context,
      tournamentTitle: (widget.tournament['title'] ?? 'Tournament').toString(),
      participants: _participants,
    );
    if (placements == null || !mounted) return;

    final res = await _controller.finishTournament(placements);
    if (!mounted) return;
    _showSnack(
      res.message ??
          (res.success
              ? 'Tournament finished and placements saved!'
              : 'Failed to finish tournament.'),
      bg: res.success ? Colors.green : Colors.redAccent,
    );
    if (res.success) {
      await _loadParticipants();
      widget.onChanged();
    }
  }

  Future<void> _save() async {
    final res = await _controller.saveChanges();
    if (!mounted) return;
    if (res.success) widget.onChanged();
    _showSnack(
      res.message ?? (res.success ? 'Tournament updated successfully!' : 'Failed to update tournament.'),
    );
  }

  Future<void> _delete() async {
    if (!await showDeleteTournamentDialog(context) || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    final res = await _controller.deleteTournament();
    if (res.success) widget.onChanged();
    messenger.showSnackBar(SnackBar(
      content: Text(res.message ?? (res.success ? 'Tournament deleted.' : 'Failed to delete tournament.')),
    ));
  }

  Widget _buildParticipantsSection() {
    final maxSlots = widget.tournament is Map
        ? widget.tournament['max_slots']
        : null;
    final countLabel = maxSlots != null
        ? '${_participants.length}/$maxSlots'
        : '${_participants.length}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _controller.isFinished ? 'FINAL STANDINGS' : 'PARTICIPANTS',
              style: const TextStyle(
                color: AppColors.accentCyan,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
            Text(
              countLabel,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_isLoadingParticipants)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.accentCyan,
                ),
              ),
            ),
          )
        else if (_participants.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'No participants registered yet.',
              style: TextStyle(color: Colors.white60, fontSize: 13),
            ),
          )
        else
          Expanded(
            child: ListView.separated(
              itemCount: _participants.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, index) {
                final p = _participants[index];
                final name = (p['name'] ?? 'Player').toString();
                final username = p['username']?.toString();
                final avatarUrl = p['avatar_url']?.toString().trim() ?? '';
                final levelCode = p['experience_level_code']?.toString();
                final placement = int.tryParse('${p['placement'] ?? ''}');
                final hasAvatar = avatarUrl.startsWith('http://') ||
                    avatarUrl.startsWith('https://');
                final initial =
                    name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'P';

                return Material(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _openPlayerProfile(p),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        children: [
                          if (placement != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.pokemonGold.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '#$placement',
                                style: const TextStyle(
                                  color: AppColors.pokemonGold,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: AppColors.primaryPurple.withValues(
                              alpha: 0.25,
                            ),
                            backgroundImage:
                                hasAvatar ? NetworkImage(avatarUrl) : null,
                            child: !hasAvatar
                                ? Text(
                                    initial,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5,
                                  ),
                                ),
                                if (username != null && username.isNotEmpty)
                                  Text(
                                    '@$username',
                                    style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (levelCode != null && levelCode.isNotEmpty)
                            Text(
                              levelCode,
                              style: const TextStyle(
                                color: AppColors.accentCyan,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (_, _) {
        final gameName = (widget.tournament['game_name'] ?? 'TCG').toString();
        final isEditing = _controller.isCreator && _controller.isEditing;

        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TournamentModalHeader(
                badgeLabel: _controller.isFinished ? '$gameName · FINISHED' : gameName,
                onClose: () => Navigator.pop(context),
              ),
              const SizedBox(height: 10),
              if (isEditing)
                Expanded(
                  child: SingleChildScrollView(
                    child: TournamentEditForm(
                      titleController: _controller.titleController,
                      locationController: _controller.locationController,
                      descriptionController: _controller.descriptionController,
                      isLoading: _controller.isLoading,
                      onCancel: () => _controller.setEditing(false),
                      onSave: _save,
                    ),
                  ),
                )
              else ...[
                TournamentDetailsBody(
                  tournament: widget.tournament,
                  isCreator: _controller.isCreator,
                  isFinished: _controller.isFinished,
                  isLoading: _controller.isLoading,
                  isRegistered: _controller.isRegisteredIn(_participants),
                  canJoin: _controller.canJoin,
                  onEditTap: () => _controller.setEditing(true),
                  onDeleteTap: _delete,
                  onJoinTap: _join,
                  onFinishTap: _finish,
                ),
                Expanded(child: _buildParticipantsSection()),
              ],
            ],
          ),
        );
      },
    );
  }
}
