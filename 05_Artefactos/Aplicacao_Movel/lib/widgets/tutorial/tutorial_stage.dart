import 'package:flutter/material.dart';

import '../../models/tutorial_step.dart';
import 'spotlight_painter.dart';
import 'tour_card.dart';
import 'tutorial_mock_screen.dart';

/// Palco de 393x852 (medidas do Figma) escalado para caber no ecrã: ecrã de
/// demonstração, scrim com recortes, destaques e cartão do passo.
class TutorialStage extends StatelessWidget {
  static const double width = 393;
  static const double height = 852;

  // Barra de navegação: 62 de altura mais 34 da barra de início do telemóvel.
  static const double navHeight = 96;
  static const double navTabWidth = width / 5;

  final TutorialStep data;
  final int step;
  final int total;
  final VoidCallback onSkip;
  final VoidCallback onBack;
  final VoidCallback onNext;

  const TutorialStage({
    super.key,
    required this.data,
    required this.step,
    required this.total,
    required this.onSkip,
    required this.onBack,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          children: [
            Positioned.fill(child: TutorialMockScreen(index: step)),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: SpotlightPainter(
                    holes: data.highlights,
                    radii: data.highlightRadii,
                    navZone: const Rect.fromLTWH(
                      0,
                      height - navHeight,
                      width,
                      navHeight,
                    ),
                    navTab: Rect.fromLTWH(
                      step * navTabWidth + 6,
                      height - navHeight + 8,
                      navTabWidth - 12,
                      46,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              top: data.cardAtBottom ? null : data.cardTop,
              bottom: data.cardAtBottom ? 16 + navHeight : null,
              width: 361,
              child: TourCard(
                tab: data.tab,
                title: data.title,
                body: data.body,
                step: step,
                total: total,
                onSkip: onSkip,
                onBack: onBack,
                onNext: onNext,
                nextLabel: step == total - 1 ? 'Finish' : 'Next',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
