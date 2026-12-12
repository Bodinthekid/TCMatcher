import 'package:flutter/material.dart';
import '../../../controllers/player/match_controller.dart';
import '../../../models/player/match_preferences_model.dart';
import '../../../models/player/matchmaking_models.dart';
import '../../../theme/app_colors.dart';
import '../../shared/fit_label.dart';
import '../../shared/shared_widgets.dart';

/// Folha para confirmar um desafio (1x1) ou os convites de uma mesa (Commander).
/// Devolve `true` se os convites foram enviados.
Future<bool?> showChallengeSheet({
  required BuildContext context,
  required List<MatchmakingPlayer> players,
  required List<GameFormat> formats,
  required int? initialFormatId,
  required PlayStyleOption initialStyle,
  required StartTimeOption initialStartTime,
  required String origin,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => _ChallengeSheet(
      players: players,
      formats: formats,
      initialFormatId: initialFormatId,
      initialStyle: initialStyle,
      initialStartTime: initialStartTime,
      origin: origin,
    ),
  );
}

class _ChallengeSheet extends StatefulWidget {
  final List<MatchmakingPlayer> players;
  final List<GameFormat> formats;
  final int? initialFormatId;
  final PlayStyleOption initialStyle;
  final StartTimeOption initialStartTime;
  final String origin;

  const _ChallengeSheet({
    required this.players,
    required this.formats,
    required this.initialFormatId,
    required this.initialStyle,
    required this.initialStartTime,
    required this.origin,
  });

  @override
  State<_ChallengeSheet> createState() => _ChallengeSheetState();
}

class _ChallengeSheetState extends State<_ChallengeSheet> {
  final MatchController _matches = MatchController.instance;

  late final List<GameFormat> _eligible;
  GameFormat? _format;
  late bool _competitive;
  late StartTimeOption _startTime;
  String? _error;

  @override
  void initState() {
    super.initState();
    final totalPlayers = widget.players.length + 1;
    _eligible = widget.formats.where((f) => f.maxPlayers >= totalPlayers).toList();
    _format = _eligible.where((f) => f.id == widget.initialFormatId).firstOrNull ??
        _eligible.where((f) => !f.isMultiplayer).firstOrNull ??
        _eligible.firstOrNull;
    _competitive = widget.initialStyle == PlayStyleOption.competitive;
    _startTime = widget.initialStartTime;
  }

  String get _startTimeApiValue => _startTime.name; // now, in30Min, tonight, thisWeekend

  String get _expiryHint {
    switch (_startTime) {
      case StartTimeOption.now:
        return 'The invite expires in 30 minutes.';
      case StartTimeOption.in30Min:
        return 'The invite expires in 1h30.';
      case StartTimeOption.tonight:
        return 'The invite expires at the end of today.';
      case StartTimeOption.thisWeekend:
        return 'The invite expires at the end of Sunday.';
    }
  }

  Future<void> _send() async {
    final format = _format;
    if (format == null) return;
    setState(() => _error = null);
    final error = await _matches.createMatch(
      formatId: format.id,
      invitedUserIds: widget.players.map((p) => p.id).toList(),
      origin: widget.origin,
      playStyle: _competitive ? 'competitive' : 'casual',
      startTime: _startTimeApiValue,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(true);
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
      );

  Widget _choiceChip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8, bottom: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.primaryPurple,
        backgroundColor: AppColors.background,
        side: BorderSide(
          color: selected ? AppColors.primaryPurple : AppColors.cardBorder,
        ),
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
        showCheckmark: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTable = widget.players.length > 1;
    final names = widget.players.map((p) => p.name).join(', ');
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: ListenableBuilder(
            listenable: _matches,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isTable ? 'Invite to your table' : 'Challenge player',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ...widget.players.take(3).map(
                          (p) => Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: UserAvatar(
                              imageUrl: p.avatarUrl,
                              size: 38,
                              statusColor: p.statusColor,
                            ),
                          ),
                        ),
                    if (widget.players.length > 3)
                      Text(
                        '+${widget.players.length - 3}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        names,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                _label('FORMAT'),
                if (_eligible.isEmpty)
                  const Text(
                    'No format of this game allows this many players.',
                    style: TextStyle(color: AppColors.textSecondary),
                  )
                else
                  Wrap(
                    children: _eligible
                        .map((f) => _choiceChip(
                              f.isMultiplayer ? '${f.name} (${f.playersLabel})' : f.name,
                              _format?.id == f.id,
                              () => setState(() => _format = f),
                            ))
                        .toList(),
                  ),
                _label('PLAY STYLE'),
                Wrap(
                  children: [
                    _choiceChip('Casual', !_competitive,
                        () => setState(() => _competitive = false)),
                    _choiceChip('Competitive', _competitive,
                        () => setState(() => _competitive = true)),
                  ],
                ),
                _label('WHEN'),
                Wrap(
                  children: StartTimeOption.values
                      .map((o) => _choiceChip(
                            o.label,
                            _startTime == o,
                            () => setState(() => _startTime = o),
                          ))
                      .toList(),
                ),
                Text(
                  _expiryHint,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(color: AppColors.errorRed, fontSize: 13),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: (_format == null || _matches.isCreating) ? null : _send,
                    icon: _matches.isCreating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.bolt, size: 18),
                    label: FitLabel(
                      isTable ? 'Send ${widget.players.length} invites' : 'Send challenge',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryPurple,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.primaryPurpleDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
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
