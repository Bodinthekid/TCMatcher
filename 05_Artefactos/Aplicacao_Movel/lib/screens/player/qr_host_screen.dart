import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../controllers/player/match_controller.dart';
import '../../models/player/match_models.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shared/fit_label.dart';
import '../../widgets/shared/shared_widgets.dart';

/// Mostra o QR de uma partida presencial. Os outros jogadores leem-no com
/// "Scan QR". Num 1x1 a partida começa sozinha; no Commander o anfitrião
/// carrega em "Start match". Devolve `true` se a partida começou.
class QrHostScreen extends StatefulWidget {
  final MatchQrCode initialCode;

  const QrHostScreen({super.key, required this.initialCode});

  @override
  State<QrHostScreen> createState() => _QrHostScreenState();
}

class _QrHostScreenState extends State<QrHostScreen> {
  final MatchController _matches = MatchController.instance;

  late MatchQrCode _code = widget.initialCode;
  Timer? _clock;
  Timer? _poll;
  bool _refreshingCode = false;
  bool _closing = false;
  String? _error;

  int get _matchId => _code.matchId;

  @override
  void initState() {
    super.initState();
    _matches.addListener(_onMatchesChanged);
    // Contagem decrescente e novo código quando o atual expira
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    // Atualiza mais depressa enquanto este ecrã está aberto
    _poll = Timer.periodic(const Duration(seconds: 3), (_) => _matches.refresh());
  }

  @override
  void dispose() {
    _clock?.cancel();
    _poll?.cancel();
    _matches.removeListener(_onMatchesChanged);
    super.dispose();
  }

  ActiveMatch? get _match => _matches.matchById(_matchId);

  void _onMatchesChanged() {
    if (!mounted || _closing) return;
    final match = _match;
    if (match != null && match.isInProgress) {
      _closing = true;
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {});
  }

  Future<void> _tick() async {
    if (!mounted) return;
    if (_code.expiresAt.isAfter(DateTime.now())) {
      setState(() {});
      return;
    }
    if (_refreshingCode) return;
    final match = _match;
    if (match != null && !match.isPending) return;
    _refreshingCode = true;
    final result = await _matches.refreshQrCode(_matchId);
    _refreshingCode = false;
    if (!mounted) return;
    setState(() {
      if (result.qr != null) {
        _code = result.qr!;
        _error = null;
      } else {
        _error = result.error;
      }
    });
  }

  Future<void> _start() async {
    final error = await _matches.start(_matchId);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _cancel() async {
    _closing = true;
    final error = await _matches.cancel(_matchId);
    if (!mounted) return;
    if (error != null) {
      _closing = false;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    Navigator.of(context).pop(false);
  }

  String get _countdown {
    final left = _code.expiresAt.difference(DateTime.now());
    if (left.isNegative) return 'Refreshing code…';
    final m = left.inMinutes;
    final s = (left.inSeconds % 60).toString().padLeft(2, '0');
    return 'New code in $m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final match = _match;
    final players = match?.acceptedParticipants ?? const <MatchParticipant>[];
    final isTable = match != null && !match.isOneVsOne;
    final qrSize = (MediaQuery.of(context).size.width * 0.62).clamp(180.0, 320.0);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: Colors.white,
        title: const Text('Start in person'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  Text(
                    match?.title ?? 'Match',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isTable
                        ? 'Each player scans this code to join your table. Tap "Start match" when everyone is in.'
                        : 'Ask your opponent to tap "Scan QR". The match starts as soon as they scan.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: QrImageView(
                      data: _code.payload,
                      version: QrVersions.auto,
                      size: qrSize,
                      backgroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _error ?? _countdown,
                    style: TextStyle(
                      color: _error == null ? AppColors.textMuted : AppColors.errorRed,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      match == null
                          ? 'PLAYERS'
                          : 'PLAYERS · ${players.length}/${match.maxPlayers}',
                      style: const TextStyle(
                        color: AppColors.accentCyan,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...players.map(
                    (p) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: UserAvatar(
                        imageUrl: p.avatarUrl,
                        size: 36,
                        statusColor: AppColors.statusOnline,
                      ),
                      title: Text(
                        p.isMe ? '${p.name} (You)' : p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                      trailing: const Icon(Icons.check_circle_rounded,
                          color: AppColors.statusOnline, size: 20),
                    ),
                  ),
                  if (players.length <= 1)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Waiting for players to scan…',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                    ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: OutlinedButton(
                            onPressed: _cancel,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.errorRed,
                              side: const BorderSide(color: AppColors.errorRed),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const FitLabel('Cancel'),
                          ),
                        ),
                      ),
                      if (isTable) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: 46,
                            child: ElevatedButton(
                              onPressed: (match != null && match.canStart && !_matches.isBusy(_matchId))
                                  ? _start
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryPurple,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: AppColors.primaryPurpleDark,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const FitLabel('Start match', icon: Icons.play_arrow_rounded),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
