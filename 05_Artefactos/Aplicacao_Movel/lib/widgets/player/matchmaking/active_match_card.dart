import 'package:flutter/material.dart';
import '../../../controllers/player/match_controller.dart';
import '../../../models/player/match_models.dart';
import '../../../screens/player/match_chat_screen.dart';
import '../../../screens/player/qr_host_screen.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/game_visuals.dart';
import '../../shared/fit_label.dart';
import '../../shared/open_direct_message.dart';
import '../../shared/shared_widgets.dart';
import 'abandon_match_dialog.dart';
import 'confirm_match_result_sheet.dart';

class ActiveMatchCard extends StatelessWidget {
  final ActiveMatch match;
  final MatchController controller;

  const ActiveMatchCard({super.key, required this.match, required this.controller});

  static String _two(int n) => n.toString().padLeft(2, '0');
  static String _clock(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

  String? get _expiryText {
    final expires = match.inviteExpiresAt;
    if (expires == null) return null;
    final diff = expires.difference(DateTime.now());
    if (diff.isNegative) return 'Invite expired';
    if (diff.inMinutes < 60) return 'Expires in ${diff.inMinutes + 1} min';
    final now = DateTime.now();
    final sameDay = expires.year == now.year &&
        expires.month == now.month &&
        expires.day == now.day;
    return sameDay
        ? 'Expires at ${_clock(expires)}'
        : 'Expires ${_two(expires.day)}/${_two(expires.month)} at ${_clock(expires)}';
  }

  String get _headline {
    final creatorName = match.creator?.name ?? 'Someone';
    if (match.isDisputed) {
      return 'Result disputed · ${match.votedCount}/${match.acceptedCount} voted';
    }
    if (match.isAwaitingResults) {
      return match.hasMyVote
          ? 'Waiting for others to confirm · ${match.votedCount}/${match.acceptedCount}'
          : 'Match finished · Confirm the winner';
    }
    if (match.isInProgress) {
      final started = match.startedAt;
      return started == null ? 'Match in progress' : 'In progress since ${_clock(started)}';
    }
    if (match.isIncomingInvite) {
      return match.isOneVsOne
          ? '$creatorName challenged you'
          : '$creatorName invited you to a table';
    }
    if (match.isCreator) {
      return match.canStart
          ? 'Ready to start · ${match.acceptedCount}/${match.activeParticipants.length} accepted'
          : 'Waiting for players · ${match.acceptedCount}/${match.activeParticipants.length} accepted';
    }
    return "You're in · waiting for $creatorName to start";
  }

  Future<void> _run(
    BuildContext context,
    Future<String?> Function(int) action, {
    String? success,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await action(match.id);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    } else if (success != null) {
      messenger.showSnackBar(SnackBar(content: Text(success)));
    }
  }

  Future<void> _finishMatch(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Finish match?', style: TextStyle(color: Colors.white)),
        content: const Text(
          'All participants will receive a notification to confirm the winner.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not yet')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryPurple),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Finish match', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    final res = await controller.finish(match.id);
    if (!context.mounted) return;
    if (res.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.error!)));
      return;
    }
    if (res.match != null) {
      await showConfirmMatchResultSheet(context: context, match: res.match!);
    }
  }

  Future<void> _confirmCancel(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Cancel match?', style: TextStyle(color: Colors.white)),
        content: Text(
          match.isInProgress
              ? "The match will not count for anyone's stats."
              : 'All invites for this match will be cancelled.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel match', style: TextStyle(color: AppColors.errorRed)),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await _run(context, controller.cancel);
    }
  }

  void _message(BuildContext context, MatchParticipant p) {
    openDirectMessage(
      context,
      userId: p.userId,
      name: p.name,
      username: p.username,
      avatarUrl: p.avatarUrl,
    );
  }

  bool get _hasTableChat =>
      !match.isOneVsOne && !match.isIncomingInvite && match.myStatus == 'ACCEPTED';

  void _openTableChat(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MatchChatScreen(match: match)),
    );
  }

  Future<void> _openMessageMenu(BuildContext context) async {
    final others = match.others;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.7,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
            children: [
              ListTile(
                leading: const Icon(Icons.forum_outlined, color: AppColors.accentCyan),
                title: const Text(
                  'Table chat',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Everyone who accepted · ${match.acceptedCount} players',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _openTableChat(context);
                },
              ),
              const Divider(color: AppColors.cardBorder),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 6, 16, 6),
                child: Text(
                  'PRIVATE MESSAGE',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              for (final p in others)
                ListTile(
                  leading: UserAvatar(
                    imageUrl: p.avatarUrl,
                    size: 34,
                    statusColor: p.isAccepted
                        ? AppColors.statusOnline
                        : AppColors.textMuted,
                  ),
                  title: Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    p.isAccepted ? 'At the table' : 'Invite pending',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chat_bubble_outline_rounded,
                      color: AppColors.accentCyan, size: 20),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _message(context, p);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _participantChip(MatchParticipant p) {
    final IconData icon;
    final Color color;
    if (match.isAwaitingConfirmation) {
      icon = p.hasReported ? Icons.check_circle_rounded : Icons.schedule_rounded;
      color = p.hasReported ? AppColors.accentCyan : AppColors.textMuted;
    } else if (p.isAccepted) {
      icon = Icons.check_circle_rounded;
      color = AppColors.statusOnline;
    } else {
      icon = Icons.schedule_rounded;
      color = AppColors.textMuted;
    }
    return Padding(
      padding: const EdgeInsets.only(right: 10, bottom: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          UserAvatar(imageUrl: p.avatarUrl, size: 28, statusColor: color),
          const SizedBox(width: 6),
          Text(
            p.isMe ? 'You' : p.name.split(' ').first,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 3),
          Icon(icon, color: color, size: 14),
        ],
      ),
    );
  }

  Widget _button({
    required String label,
    required VoidCallback? onPressed,
    bool primary = false,
    bool danger = false,
    IconData? icon,
  }) {
    final style = primary
        ? ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryPurple,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.primaryPurpleDark,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          )
        : OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            foregroundColor: danger ? AppColors.errorRed : Colors.white,
            side: BorderSide(color: danger ? AppColors.errorRed : AppColors.cardBorder),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          );
    final child = FitLabel(label, icon: icon);
    return SizedBox(
      height: 40,
      child: primary
          ? ElevatedButton(onPressed: onPressed, style: style, child: child)
          : OutlinedButton(onPressed: onPressed, style: style, child: child),
    );
  }

  /// Mostra o QR desta partida (ex.: desafio aceite e já estão juntos na loja).
  Future<void> _showQr(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    final result = await controller.refreshQrCode(match.id);
    final qr = result.qr;
    if (qr == null) {
      messenger.showSnackBar(SnackBar(content: Text(result.error ?? 'Could not create the QR.')));
      return;
    }
    final started = await navigator.push<bool>(
      MaterialPageRoute(builder: (_) => QrHostScreen(initialCode: qr)),
    );
    if (started == true) {
      messenger.showSnackBar(const SnackBar(content: Text('Match started. Good luck!')));
    }
  }

  /// Loja sugerida para jogarem (a mais perto do ponto médio dos jogadores).
  Widget _suggestedStore(SuggestedStore store) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.storefront_outlined, color: AppColors.accentCyan, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Suggested place: ${store.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (store.subtitle.isNotEmpty)
                  Text(
                    store.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _actions(BuildContext context) {
    final busy = controller.isBusy(match.id);
    final others = match.others;
    final chatWith = match.isIncomingInvite
        ? match.creator
        : (others.length == 1 ? others.first : null);

    final buttons = <Widget>[];

    if (match.isAwaitingConfirmation) {
      buttons.add(Expanded(
        child: _button(
          label: match.hasMyVote && !match.isDisputed
              ? 'Update vote'
              : 'Confirm winner',
          primary: true,
          icon: Icons.emoji_events_outlined,
          onPressed: busy
              ? null
              : () => showConfirmMatchResultSheet(context: context, match: match),
        ),
      ));
    } else if (match.isIncomingInvite) {
      buttons.add(Expanded(
        child: _button(
          label: 'Accept',
          primary: true,
          onPressed: busy
              ? null
              : () => _run(context, controller.accept, success: 'Invite accepted.'),
        ),
      ));
      buttons.add(const SizedBox(width: 8));
      buttons.add(Flexible(
        child: _button(
          label: 'Decline',
          onPressed: busy ? null : () => _run(context, controller.decline),
        ),
      ));
    } else if (match.isPending && match.isCreator) {
      buttons.add(Expanded(
        child: _button(
          label: 'Start match',
          primary: true,
          icon: Icons.play_arrow_rounded,
          onPressed: (busy || !match.canStart)
              ? null
              : () => _run(context, controller.start, success: 'Match started. Good luck!'),
        ),
      ));
      buttons.add(const SizedBox(width: 8));
      buttons.add(Flexible(
        child: _button(
          label: 'Cancel',
          danger: true,
          onPressed: busy ? null : () => _confirmCancel(context),
        ),
      ));
    } else if (match.isPending) {
      buttons.add(Expanded(
        child: _button(
          label: 'Leave',
          danger: true,
          onPressed: busy ? null : () => _run(context, controller.decline),
        ),
      ));
    } else if (match.isInProgress) {
      buttons.add(Expanded(
        child: _button(
          label: 'Finish match',
          primary: true,
          icon: Icons.flag_rounded,
          onPressed: busy ? null : () => _finishMatch(context),
        ),
      ));
      if (match.isCreator) {
        buttons.add(const SizedBox(width: 8));
        buttons.add(Flexible(
          child: _button(
            label: 'Cancel',
            danger: true,
            onPressed: busy ? null : () => _confirmCancel(context),
          ),
        ));
      }
    }

    if (_hasTableChat || chatWith != null) {
      if (buttons.isNotEmpty) buttons.add(const SizedBox(width: 8));
      final chatButton = _hasTableChat
          ? _button(
              label: 'Chat',
              icon: Icons.forum_outlined,
              onPressed: () => _openMessageMenu(context),
            )
          : _button(
              label: 'Message',
              icon: Icons.chat_bubble_outline_rounded,
              onPressed: () => _message(context, chatWith!),
            );
      buttons.add(
        buttons.isEmpty ? Expanded(child: chatButton) : Flexible(child: chatButton),
      );
    }
    return buttons;
  }

  @override
  Widget build(BuildContext context) {
    final visuals = GameVisuals.of(match.gameId);
    final highlight =
        match.isIncomingInvite || match.isInProgress || match.isAwaitingConfirmation;
    final borderColor = match.isDisputed
        ? AppColors.errorRed
        : (highlight ? AppColors.accentCyan : AppColors.cardBorder);
    final expiry = match.isPending ? _expiryText : null;
    final actions = _actions(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor,
          width: highlight ? 1.3 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(visuals.icon, color: visuals.color, size: 18),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: Text(
                  '${match.title} · ${match.styleLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (expiry != null) ...[
                const SizedBox(width: 8),
                Flexible(
                  flex: 2,
                  child: Text(
                    expiry,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5),
                  ),
                ),
              ],
              // A jogar ou a votar: menu com "Abandon match" (desistência = derrota)
              if (match.myStatus == 'ACCEPTED' &&
                  (match.isInProgress || match.isAwaitingConfirmation)) ...[
                const SizedBox(width: 4),
                SizedBox(
                  width: 32,
                  height: 32,
                  child: PopupMenuButton<String>(
                    tooltip: 'More',
                    padding: EdgeInsets.zero,
                    color: AppColors.surfaceLight,
                    icon: const Icon(Icons.more_vert_rounded,
                        color: AppColors.textSecondary, size: 20),
                    onSelected: (value) {
                      if (value == 'abandon') confirmAndAbandonMatch(context, match);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'abandon',
                        child: Row(
                          children: [
                            Icon(Icons.exit_to_app_rounded, color: AppColors.errorRed, size: 18),
                            SizedBox(width: 8),
                            Text('Abandon match', style: TextStyle(color: AppColors.errorRed)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              // Quem criou pode mostrar o QR para começar na hora, frente a frente
              if (match.isPending && match.isCreator) ...[
                const SizedBox(width: 4),
                SizedBox(
                  width: 32,
                  height: 32,
                  child: IconButton(
                    tooltip: 'Show QR to start in person',
                    padding: EdgeInsets.zero,
                    onPressed: () => _showQr(context),
                    icon: const Icon(Icons.qr_code_rounded,
                        color: AppColors.accentCyan, size: 20),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _headline,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          if (match.suggestedStore != null && (match.isPending || match.isInProgress))
            _suggestedStore(match.suggestedStore!),
          Wrap(children: match.activeParticipants.map(_participantChip).toList()),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(children: actions),
          ],
        ],
      ),
    );
  }
}

class ActiveMatchesSection extends StatelessWidget {
  final MatchController controller;

  const ActiveMatchesSection({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final matches = controller.matches;
    if (matches.isEmpty) return const SizedBox.shrink();

    final expanded = controller.sectionExpanded;
    final hasActionNeeded = controller.incomingInviteCount > 0;

    int rank(ActiveMatch m) {
      if (m.needsMyConfirmation) return 0;
      if (m.isIncomingInvite) return 1;
      if (m.isInProgress) return 2;
      if (m.isAwaitingConfirmation) return 3;
      return 4;
    }

    final ordered = [...matches]..sort((a, b) => rank(a).compareTo(rank(b)));

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: controller.toggleSection,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: hasActionNeeded ? AppColors.accentCyan : AppColors.cardBorder,
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.sports_esports_outlined,
                      color: AppColors.accentCyan, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'YOUR MATCHES · ${matches.length}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.accentCyan,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        if (!expanded) ...[
                          const SizedBox(height: 3),
                          Text(
                            controller.sectionSummary,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (hasActionNeeded) ...[
                    const SizedBox(width: 8),
                    Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(
                        color: AppColors.errorRed,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                  const SizedBox(width: 6),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(Icons.expand_more_rounded,
                        color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(
                      children: [
                        for (final m in ordered) ...[
                          ActiveMatchCard(match: m, controller: controller),
                          if (m != ordered.last) const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
