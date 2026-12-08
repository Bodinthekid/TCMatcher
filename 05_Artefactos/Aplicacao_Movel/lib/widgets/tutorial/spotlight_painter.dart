import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Scrim escuro com recortes arredondados e contorno ciano que destacam as
/// zonas do ecrã de demonstração a explicar.
class SpotlightPainter extends CustomPainter {
  final List<Rect> holes;
  final List<double> radii;

  SpotlightPainter({required this.holes, required this.radii});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRect(Offset.zero & size);
    for (var i = 0; i < holes.length; i++) {
      path.addRRect(
        RRect.fromRectAndRadius(holes[i], Radius.circular(radii[i])),
      );
    }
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
  }

  @override
  bool shouldRepaint(covariant SpotlightPainter old) =>
      old.holes != holes || old.radii != radii;
}
