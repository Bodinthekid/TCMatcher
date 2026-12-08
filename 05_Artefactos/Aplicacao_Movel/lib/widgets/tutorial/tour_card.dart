import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import 'tour_button.dart';
import 'tour_progress_dots.dart';

/// Cartão de cada passo: separador, título, texto, progresso e botões.
class TourCard extends StatelessWidget {
  final String tab;
  final String title;
  final String body;
  final int step;
  final int total;
  final String nextLabel;
  final VoidCallback onSkip;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const TourCard({
    super.key,
    required this.tab,
    required this.title,
    required this.body,
    required this.step,
    required this.total,
    required this.nextLabel,
    required this.onSkip,
    required this.onBack,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.primaryPurpleDark),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 16,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accentCyanDark,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  tab,
                  style: const TextStyle(
                    color: AppColors.accentCyan,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onSkip,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  child: Text(
                    'Saltar',
                    style: TextStyle(
                      color: AppColors.accentCyan,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 22,
              height: 28 / 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            body,
            style: TextStyle(
              color: AppColors.textPrimary.withValues(alpha: 0.85),
              fontSize: 15,
              height: 21 / 15,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TourProgressDots(step: step, total: total),
              Row(
                children: [
                  TourButton(label: 'Voltar', onTap: onBack, outline: true),
                  const SizedBox(width: 8),
                  TourButton(label: nextLabel, onTap: onNext),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
