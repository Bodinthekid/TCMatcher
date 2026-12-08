import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Indicador de progresso do tutorial (o ponto ativo é alongado).
class TourProgressDots extends StatelessWidget {
  final int step;
  final int total;

  const TourProgressDots({super.key, required this.step, required this.total});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(total, (i) {
        final active = i == step;
        return Container(
          margin: EdgeInsets.only(right: i == total - 1 ? 0 : 6),
          width: active ? 22 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: active ? AppColors.primaryPurple : AppColors.cardBorder,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}
