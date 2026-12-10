import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Scrim escuro com recortes arredondados e contorno ciano que destacam as
/// zonas do ecrã de demonstração a explicar.
///
/// A barra de navegação fica sempre visível ([navZone] não é escurecida) e o
/// separador do passo atual tem contorno ciano ([navTab]).
class SpotlightPainter extends CustomPainter {
  final List<Rect> holes;
  final List<double> radii;
  final Rect navZone;
  final Rect navTab;

  SpotlightPainter({
    required this.holes,
    required this.radii,
    required this.navZone,
    required this.navTab,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRect(Offset.zero & size);
    for (var i = 0; i < holes.length; i++) {
      path.addRRect(
        RRect.fromRectAndRadius(holes[i], Radius.circular(radii[i])),
      );
    }
    // Recorte da barra de navegação, sem contorno
    path.addRect(navZone);
    path.fillType = PathFillType.evenOdd;
    canvas.drawPath(
      path,
      Paint()..color = AppColors.background.withValues(alpha: 0.82),
    );

    final border = Paint()
      ..color = AppColors.accentCyan
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 0; i < holes.length; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(holes[i], Radius.circular(radii[i])),
        border,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(navTab, const Radius.circular(14)),
      border,
    );
  }

  @override
  bool shouldRepaint(covariant SpotlightPainter old) =>
      old.holes != holes ||
      old.radii != radii ||
      old.navZone != navZone ||
      old.navTab != navTab;
}
