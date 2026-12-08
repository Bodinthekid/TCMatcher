import 'package:flutter/material.dart';

/// Um passo do tutorial de onboarding: texto do cartão e zonas do ecrã de
/// demonstração que ficam em destaque. As coordenadas são relativas ao palco
/// de 393x852 usado pelo tutorial.
class TutorialStep {
  final String tab;
  final String title;
  final String body;
  final List<Rect> highlights;
  final List<double> highlightRadii;
  final double cardTop;

  /// Ancora o cartão à base do palco (cresce para cima se o texto quebrar).
  final bool cardAtBottom;

  const TutorialStep({
    required this.tab,
    required this.title,
    required this.body,
    required this.highlights,
    required this.highlightRadii,
    required this.cardTop,
    this.cardAtBottom = false,
  });
}

/// Linha do resumo mostrado no ecrã final do tutorial.
class TutorialSummaryItem {
  final IconData icon;
  final String title;
  final String subtitle;

  const TutorialSummaryItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}
