import 'package:flutter/material.dart';

/// Rótulo de botão (ícone opcional + texto) que encolhe para caber no espaço
/// disponível em vez de estourar, em qualquer tamanho de ecrã.
class FitLabel extends StatelessWidget {
  final String text;
  final IconData? icon;
  final double iconSize;
  final TextStyle? style;

  const FitLabel(
    this.text, {
    super.key,
    this.icon,
    this.iconSize = 16,
    this.style = const TextStyle(fontWeight: FontWeight.w700),
  });

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: iconSize),
            const SizedBox(width: 6),
          ],
          Text(text, maxLines: 1, softWrap: false, style: style),
        ],
      ),
    );
  }
}
