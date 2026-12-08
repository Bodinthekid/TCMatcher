import 'package:flutter/material.dart';

import '../../data/tutorial_steps_mock.dart';
import '../../theme/app_colors.dart';
import 'tour_button.dart';
import 'tutorial_summary_row.dart';

/// Ecrã final "Tudo pronto!" com o resumo dos separadores e os botões de
/// criar conta ou voltar ao login.
class TutorialDoneView extends StatelessWidget {
  final VoidCallback onCreateAccount;
  final VoidCallback onHaveAccount;

  const TutorialDoneView({
    super.key,
    required this.onCreateAccount,
    required this.onHaveAccount,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
        child: Column(
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: AppColors.accentCyanDark,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check,
                color: AppColors.accentCyan,
                size: 44,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Tudo pronto!',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 30,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 11),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                'Cria a tua conta, escolhe os teus jogos e começa a encontrar adversários perto de ti.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary.withValues(alpha: 0.85),
                  fontSize: 16,
                  height: 23 / 16,
                ),
              ),
            ),
            const SizedBox(height: 28),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < tutorialSummaryItems.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, color: AppColors.cardBorder),
                    TutorialSummaryRow(item: tutorialSummaryItems[i]),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 28),
            TourButton(
              label: 'Criar conta',
              onTap: onCreateAccount,
              width: double.infinity,
              height: 54,
            ),
            const SizedBox(height: 12),
            TourButton(
              label: 'Já tenho conta',
              onTap: onHaveAccount,
              outline: true,
              width: double.infinity,
              height: 54,
            ),
          ],
        ),
      ),
    );
  }
}
