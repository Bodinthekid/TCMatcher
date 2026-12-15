// Corpo do modal de detalhes de um torneio.
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import 'tournament_action_buttons.dart';

class TournamentDetailsBody extends StatelessWidget {
  final dynamic tournament;
  final bool isCreator;
  final bool isFinished;
  final bool isLoading;
  final bool isRegistered;
  final bool canJoin;
  final VoidCallback onEditTap;
  final VoidCallback onDeleteTap;
  final VoidCallback onJoinTap;
  final VoidCallback? onFinishTap;

  const TournamentDetailsBody({
    super.key,
    required this.tournament,
    required this.isCreator,
    this.isFinished = false,
    required this.isLoading,
    this.isRegistered = false,
    this.canJoin = true,
    required this.onEditTap,
    required this.onDeleteTap,
    required this.onJoinTap,
    this.onFinishTap,
  });

  String _formatDate() {
    if (tournament['start_time'] == null) return 'Time not set';
    try {
      final dt = DateTime.parse(tournament['start_time'].toString()).toLocal();
      String p(int n) => n.toString().padLeft(2, '0');
      return '${p(dt.day)}/${p(dt.month)}/${dt.year} • ${p(dt.hour)}:${p(dt.minute)}';
    } catch (_) {
      return 'Time not set';
    }
  }

  Widget _infoRow(IconData icon, String text) => Row(
        children: [
          Icon(icon, color: AppColors.accentCyan, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final organizer = (tournament['organizer_name'] ?? 'Unknown Creator').toString();
    final desc = (tournament['description'] ?? '').toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          (tournament['title'] ?? 'Tournament').toString(),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Organized by $organizer',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 16),
        _infoRow(
          Icons.location_on_outlined,
          (tournament['location_name'] ?? 'Location not specified').toString(),
        ),
        const SizedBox(height: 8),
        _infoRow(
          Icons.people_outline,
          '${tournament['max_slots'] ?? 8} Maximum Player Slots',
        ),
        const SizedBox(height: 8),
        _infoRow(Icons.access_time, _formatDate()),
        const SizedBox(height: 16),
        const Divider(color: Colors.white10),
        const SizedBox(height: 8),
        const Text(
          'Description & Rules',
          style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          desc.isEmpty ? 'No description provided for this event.' : desc,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 20),
        TournamentActionButtons(
          isCreator: isCreator,
          isFinished: isFinished,
          isLoading: isLoading,
          isRegistered: isRegistered,
          canJoin: canJoin,
          onEditTap: onEditTap,
          onDeleteTap: onDeleteTap,
          onJoinTap: onJoinTap,
          onFinishTap: onFinishTap,
        ),
      ],
    );
  }
}
