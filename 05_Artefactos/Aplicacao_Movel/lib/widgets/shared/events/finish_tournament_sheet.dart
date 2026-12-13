import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

/// Folha para o criador terminar o torneio e ordenar/definir as posições finais
/// de cada participante (1º lugar, 2º lugar, 3º lugar, ...).
Future<List<Map<String, dynamic>>?> showFinishTournamentSheet({
  required BuildContext context,
  required String tournamentTitle,
  required List<Map<String, dynamic>> participants,
}) {
  return showModalBottomSheet<List<Map<String, dynamic>>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _FinishTournamentSheet(
      tournamentTitle: tournamentTitle,
      participants: participants,
    ),
  );
}

class _FinishTournamentSheet extends StatefulWidget {
  final String tournamentTitle;
  final List<Map<String, dynamic>> participants;

  const _FinishTournamentSheet({
    required this.tournamentTitle,
    required this.participants,
  });

  @override
  State<_FinishTournamentSheet> createState() => _FinishTournamentSheetState();
}

class _FinishTournamentSheetState extends State<_FinishTournamentSheet> {
  late final List<Map<String, dynamic>> _ordered =
      widget.participants.map((p) => Map<String, dynamic>.from(p)).toList();

  int _userIdOf(Map<String, dynamic> p) {
    final raw = p['user_id'] ?? p['id'];
    return raw is int ? raw : int.tryParse('$raw') ?? 0;
  }

  void _move(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _ordered.length) return;
    setState(() {
      final item = _ordered.removeAt(index);
      _ordered.insert(target, item);
    });
  }

  String _ordinal(int n) {
    final mod100 = n % 100;
    if (mod100 >= 11 && mod100 <= 13) return '${n}th';
    return switch (n % 10) {
      1 => '${n}st',
      2 => '${n}nd',
      3 => '${n}rd',
      _ => '${n}th',
    };
  }

  Color _medalColor(int pos) => switch (pos) {
        1 => AppColors.pokemonGold,
        2 => Colors.white70,
        3 => AppColors.magicOrange,
        _ => AppColors.accentCyan,
      };

  void _confirm() {
    final placements = <Map<String, dynamic>>[];
    for (var i = 0; i < _ordered.length; i++) {
      final uid = _userIdOf(_ordered[i]);
      if (uid > 0) {
        placements.add({'user_id': uid, 'placement': i + 1});
      }
    }
    Navigator.pop(context, placements);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Finish Tournament',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                  ),
                ],
              ),
              Text(
                'Order participants from 1st place down for "${widget.tournamentTitle}". Only finished tournaments appear on player profiles.',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              if (_ordered.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'No participants registered. You can still finish this tournament.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _ordered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final p = _ordered[index];
                      final pos = index + 1;
                      final name = (p['name'] ?? 'Player').toString();
                      final username = p['username']?.toString();

                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 32,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _medalColor(pos).withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _ordinal(pos),
                                style: TextStyle(
                                  color: _medalColor(pos),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (username != null && username.isNotEmpty)
                                    Text(
                                      '@$username',
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: index == 0 ? null : () => _move(index, -1),
                              icon: Icon(
                                Icons.arrow_upward_rounded,
                                size: 18,
                                color: index == 0 ? Colors.white24 : AppColors.accentCyan,
                              ),
                            ),
                            IconButton(
                              onPressed: index == _ordered.length - 1
                                  ? null
                                  : () => _move(index, 1),
                              icon: Icon(
                                Icons.arrow_downward_rounded,
                                size: 18,
                                color: index == _ordered.length - 1
                                    ? Colors.white24
                                    : AppColors.accentCyan,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: _confirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.emoji_events_outlined, size: 18),
                  label: const Text(
                    'Finish & Save Placements',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
