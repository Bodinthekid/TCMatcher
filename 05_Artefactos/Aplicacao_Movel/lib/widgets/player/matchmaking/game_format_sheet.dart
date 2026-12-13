import 'package:flutter/material.dart';
import '../../../controllers/player/matchmaking_controller.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/game_visuals.dart';

/// Folha para escolher o jogo e o formato do matchmaking.
Future<void> showGameFormatSheet({
  required BuildContext context,
  required MatchmakingController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => ListenableBuilder(
      listenable: controller,
      builder: (sheetContext, _) => _GameFormatSheetBody(controller: controller),
    ),
  );
}

class _GameFormatSheetBody extends StatelessWidget {
  final MatchmakingController controller;

  const _GameFormatSheetBody({required this.controller});

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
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

  Widget _choice({
    required String label,
    String? subtitle,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
    Color? iconColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        // Material próprio: a cor e o efeito de toque da ListTile ficam visíveis
        type: MaterialType.transparency,
        child: ListTile(
        onTap: onTap,
        tileColor: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? AppColors.accentCyan : AppColors.cardBorder,
          ),
        ),
        leading: icon == null
            ? null
            : Icon(icon, color: iconColor ?? AppColors.accentCyan),
        title: Text(
          label,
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = controller.preferences;
    final games = controller.games;
    final formats = controller.formatsForGame(prefs.gameId);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 0),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Game & format',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            if (games.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Could not load the games. Check your connection and try again.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              )
            else ...[
              _sectionLabel('GAME'),
              ...games.map((g) {
                final visuals = GameVisuals.of(g.id);
                return _choice(
                  label: g.name,
                  icon: visuals.icon,
                  iconColor: visuals.color,
                  selected: g.id == prefs.gameId,
                  onTap: () => controller.updateGame(g.id),
                );
              }),
              _sectionLabel('FORMAT'),
              _choice(
                label: 'Any format',
                selected: prefs.formatId == null,
                onTap: () => controller.updateFormat(null),
              ),
              ...formats.map(
                (f) => _choice(
                  label: f.name,
                  subtitle: f.playersLabel,
                  selected: f.id == prefs.formatId,
                  onTap: () => controller.updateFormat(f.id),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
