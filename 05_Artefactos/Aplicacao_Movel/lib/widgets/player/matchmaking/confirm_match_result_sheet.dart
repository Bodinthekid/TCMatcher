import 'package:flutter/material.dart';
import '../../../controllers/player/match_controller.dart';
import '../../../models/player/match_models.dart';
import '../../../models/player/player_profile_data.dart';
import '../../../theme/app_colors.dart';
import '../../shared/shared_widgets.dart';
import 'rate_opponents_sheet.dart';

/// Folha real ligada ao backend para confirmar o vencedor (ou empate) de uma partida.
/// Quando todos confirmam o mesmo vencedor, oferece de imediato a avaliação dos oponentes.
Future<bool?> showConfirmMatchResultSheet({
  required BuildContext context,
  required ActiveMatch match,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _ConfirmMatchResultSheet(match: match),
  );
}

class _ConfirmMatchResultSheet extends StatefulWidget {
  final ActiveMatch match;

  const _ConfirmMatchResultSheet({required this.match});

  @override
  State<_ConfirmMatchResultSheet> createState() =>
      _ConfirmMatchResultSheetState();
}

class _ConfirmMatchResultSheetState extends State<_ConfirmMatchResultSheet> {
  int? _selectedWinnerId;
  bool _selectedDraw = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final me = widget.match.myParticipant;
    if (me != null && me.hasReported) {
      _selectedDraw = me.reportedDraw;
      _selectedWinnerId = me.reportedWinnerId;
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting || (!_selectedDraw && _selectedWinnerId == null)) return;
    setState(() => _isSubmitting = true);

    final res = await MatchController.instance.reportResult(
      widget.match.id,
      winnerId: _selectedWinnerId,
      isDraw: _selectedDraw,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res.error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(res.error!)));
      return;
    }

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmedMatch = res.match ?? widget.match;
    navigator.pop(true);

    if (res.matchStatus == 'CONFIRMED') {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Result confirmed! Profile stats updated.'),
        ),
      );
      final opponents = confirmedMatch.unratedOpponents
          .map(
            (p) => MatchOpponentSummary(
              userId: p.userId,
              name: p.name,
              username: p.username,
              avatarUrl: p.avatarUrl,
            ),
          )
          .toList();
      if (opponents.isNotEmpty && navigator.context.mounted) {
        await showRateOpponentsSheet(
          context: navigator.context,
          matchId: confirmedMatch.id,
          matchTitle: confirmedMatch.title,
          opponents: opponents,
        );
      }
    } else if (res.matchStatus == 'DISPUTED') {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Votes did not match. Please confirm the same winner.'),
        ),
      );
    } else {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Confirmation sent! Waiting for other players.'),
        ),
      );
    }
  }

  Widget _choiceTile({
    required String title,
    String? subtitle,
    Widget? leading,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: _isSubmitting ? null : onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? AppColors.accentCyan : AppColors.cardBorder,
          ),
        ),
        tileColor: AppColors.background,
        leading: leading,
        title: Text(
          title,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
        trailing: Icon(
          selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          color: selected ? AppColors.accentCyan : AppColors.textMuted,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final participants = widget.match.acceptedParticipants;
    final canSubmit = !_isSubmitting && (_selectedDraw || _selectedWinnerId != null);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.match.isDisputed
                  ? 'Resolve Match Winner'
                  : 'Confirm Match Winner',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.match.title} · All players must confirm the same winner to update stats.',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
              ),
            ),
            if (widget.match.isDisputed) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.lossRedBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.errorRed),
                ),
                child: const Text(
                  'Disputed result: participants picked different winners. Select the agreed winner to validate.',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ],
            const SizedBox(height: 14),
            ...participants.map((p) {
              final selected = !_selectedDraw && _selectedWinnerId == p.userId;
              return _choiceTile(
                title: p.isMe ? '${p.name} (You)' : p.name,
                subtitle: p.hasReported ? 'Confirmed vote' : 'Waiting for vote',
                leading: UserAvatar(
                  imageUrl: p.avatarUrl,
                  size: 36,
                  statusColor: p.hasReported
                      ? AppColors.statusOnline
                      : AppColors.textMuted,
                ),
                selected: selected,
                onTap: () => setState(() {
                  _selectedDraw = false;
                  _selectedWinnerId = p.userId;
                }),
              );
            }),
            _choiceTile(
              title: 'Draw',
              leading: const CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.surfaceLight,
                child: Icon(Icons.handshake_outlined, color: AppColors.accentCyan, size: 18),
              ),
              selected: _selectedDraw,
              onTap: () => setState(() {
                _selectedDraw = true;
                _selectedWinnerId = null;
              }),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: canSubmit ? _submit : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Confirm Result',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
