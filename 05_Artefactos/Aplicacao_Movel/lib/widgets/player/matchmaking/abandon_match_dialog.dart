import 'package:flutter/material.dart';
import '../../../controllers/player/match_controller.dart';
import '../../../models/player/match_models.dart';
import '../../../theme/app_colors.dart';

/// Pergunta se o jogador quer mesmo abandonar e, se sim, abandona.
/// Desistência = derrota para quem sai (e fica registada no perfil).
/// Devolve `true` se abandonou.
Future<bool> confirmAndAbandonMatch(BuildContext context, ActiveMatch match) async {
  final others = match.acceptedOthers;
  final String consequence;
  if (others.length <= 1) {
    final name = others.isEmpty ? 'your opponent' : others.first.name;
    consequence = 'It counts as a loss for you and $name wins the match.';
  } else {
    consequence = 'It counts as a loss for you. The table continues without you.';
  }

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Abandon match?', style: TextStyle(color: Colors.white)),
      content: Text(
        '$consequence\n\nAbandoned matches are shown on your profile.',
        style: const TextStyle(color: AppColors.textSecondary),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Keep playing'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Abandon', style: TextStyle(color: AppColors.errorRed)),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return false;

  final messenger = ScaffoldMessenger.of(context);
  final error = await MatchController.instance.abandon(match.id);
  messenger.showSnackBar(SnackBar(
    content: Text(error ?? 'You left the match. It counts as a loss.'),
  ));
  return error == null;
}
