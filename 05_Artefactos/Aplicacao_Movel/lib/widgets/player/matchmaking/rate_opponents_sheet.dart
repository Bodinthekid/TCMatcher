// Folha para avaliar os adversários depois de uma partida (0–5 estrelas e comentário).
// Envia para POST /api/matches/:id/rate.
import 'package:flutter/material.dart';
import '../../../controllers/player/match_controller.dart';
import '../../../models/player/player_profile_data.dart';
import '../../../theme/app_colors.dart';
import '../../shared/shared_widgets.dart';

Future<bool?> showRateOpponentsSheet({
  required BuildContext context,
  required int matchId,
  required String matchTitle,
  required List<MatchOpponentSummary> opponents,
}) {
  if (opponents.isEmpty) return Future.value(false);
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _RateOpponentsSheet(
      matchId: matchId,
      matchTitle: matchTitle,
      opponents: opponents,
    ),
  );
}

class _RateOpponentsSheet extends StatefulWidget {
  final int matchId;
  final String matchTitle;
  final List<MatchOpponentSummary> opponents;

  const _RateOpponentsSheet({
    required this.matchId,
    required this.matchTitle,
    required this.opponents,
  });

  @override
  State<_RateOpponentsSheet> createState() => _RateOpponentsSheetState();
}

class _RateOpponentsSheetState extends State<_RateOpponentsSheet> {
  late final Map<int, int> _stars = {
    for (final o in widget.opponents) o.userId: 5,
  };
  late final Map<int, TextEditingController> _comments = {
    for (final o in widget.opponents) o.userId: TextEditingController(),
  };
  bool _submitting = false;

  @override
  void dispose() {
    for (final c in _comments.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);

    final payload = widget.opponents
        .map((o) => {
              'rated_id': o.userId,
              'stars': _stars[o.userId] ?? 0,
              'comment': _comments[o.userId]?.text.trim() ?? '',
            })
        .toList();

    final err = await MatchController.instance.rateOpponents(
      widget.matchId,
      payload,
    );
    if (!mounted) return;

    setState(() => _submitting = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    Navigator.pop(context, true);
  }

  Widget _opponentCard(MatchOpponentSummary opponent) {
    final currentStars = _stars[opponent.userId] ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(
                imageUrl: opponent.avatarUrl,
                size: 36,
                statusColor: AppColors.accentCyan,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  opponent.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$currentStars/5',
                style: const TextStyle(
                  color: AppColors.pokemonGold,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              GestureDetector(
                onTap: () => setState(() => _stars[opponent.userId] = 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: currentStars == 0
                        ? AppColors.primaryPurple
                        : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '0 ★',
                    style: TextStyle(
                      color: currentStars == 0
                          ? Colors.white
                          : AppColors.textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ...List.generate(5, (i) {
                final starValue = i + 1;
                final filled = starValue <= currentStars;
                return IconButton(
                  onPressed: () => setState(() {
                    _stars[opponent.userId] =
                        (currentStars == starValue) ? 0 : starValue;
                  }),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  constraints: const BoxConstraints(),
                  icon: Icon(
                    filled ? Icons.star_rounded : Icons.star_border_rounded,
                    color: AppColors.pokemonGold,
                    size: 28,
                  ),
                );
              }),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _comments[opponent.userId],
            maxLines: 2,
            maxLength: 300,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Add a short comment (optional)...',
              hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
              counterStyle: const TextStyle(color: AppColors.textMuted, fontSize: 11),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Rate your opponents',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _submitting ? null : () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                Text(
                  widget.matchTitle,
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                ...widget.opponents.map(_opponentCard),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryPurple,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Submit Ratings',
                            style: TextStyle(fontWeight: FontWeight.w700),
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
