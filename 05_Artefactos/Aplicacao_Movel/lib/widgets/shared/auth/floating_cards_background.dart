// Fundo animado dos ecrãs de entrada: cartas a flutuar devagar sobre a cor
// sólida da app, cada uma com a cor e o ícone de um dos jogos da app
// (Magic, Pokémon, One Piece e Yu-Gi-Oh!). Só decorativo: não recebe toques.
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';

class FloatingCardsBackground extends StatefulWidget {
  const FloatingCardsBackground({super.key});

  @override
  State<FloatingCardsBackground> createState() => _FloatingCardsBackgroundState();
}

/// Posição (em fração do ecrã), inclinação, tamanho e aparência de uma carta.
class _CardSpec {
  final double x;
  final double y;
  final double angle;
  final double scale;
  final Color color;
  final IconData icon;
  final double phase;

  const _CardSpec({
    required this.x,
    required this.y,
    required this.angle,
    required this.scale,
    required this.color,
    required this.icon,
    required this.phase,
  });
}

class _FloatingCardsBackgroundState extends State<FloatingCardsBackground>
    with SingleTickerProviderStateMixin {
  // Um ciclo lento e contínuo; cada carta usa uma fase diferente.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  // Cartas encostadas às margens, para não taparem o formulário.
  static const List<_CardSpec> _cards = [
    _CardSpec(x: -0.06, y: 0.07, angle: -0.38, scale: 1.0,
        color: AppColors.magicOrange, icon: Icons.local_fire_department_outlined, phase: 0.0),
    _CardSpec(x: 0.74, y: 0.04, angle: 0.32, scale: 0.92,
        color: AppColors.pokemonGold, icon: Icons.catching_pokemon, phase: 0.27),
    _CardSpec(x: 0.80, y: 0.60, angle: 0.24, scale: 1.05,
        color: AppColors.onePieceBlue, icon: Icons.anchor_rounded, phase: 0.52),
    _CardSpec(x: -0.08, y: 0.70, angle: -0.20, scale: 0.95,
        color: AppColors.yugiohPurple, icon: Icons.change_history_rounded, phase: 0.78),
    _CardSpec(x: 0.40, y: 0.90, angle: 0.10, scale: 0.72,
        color: AppColors.accentCyan, icon: Icons.style_rounded, phase: 0.40),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Desenha uma carta: gradiente na cor do jogo, contorno, brilho à volta,
  /// moldura interior e o ícone do jogo ao centro (tudo à escala da carta).
  Widget _card(_CardSpec spec) {
    const w = 96.0;
    const h = 134.0;
    return Container(
      width: w * spec.scale,
      height: h * spec.scale,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14 * spec.scale),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            spec.color.withValues(alpha: 0.55),
            spec.color.withValues(alpha: 0.10),
          ],
        ),
        border: Border.all(color: spec.color.withValues(alpha: 0.65), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: spec.color.withValues(alpha: 0.35),
            blurRadius: 28,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Padding(
        // moldura interior, como numa carta verdadeira
        padding: EdgeInsets.all(7 * spec.scale),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9 * spec.scale),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Center(
            child: Icon(
              spec.icon,
              size: 36 * spec.scale,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // IgnorePointer: os toques passam para o formulário por cima.
    // RepaintBoundary: a animação só redesenha esta camada, não o ecrã todo.
    return IgnorePointer(
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            return Stack(
              children: [
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    return Stack(
                      children: [
                        for (final spec in _cards)
                          Builder(builder: (context) {
                            // t percorre um círculo completo por ciclo; a fase de cada
                            // carta desfasa o movimento para não se mexerem todas juntas.
                            final t = (_controller.value + spec.phase) * 2 * math.pi;
                            final dy = math.sin(t) * 14;
                            final dx = math.cos(t) * 6;
                            final rotation = spec.angle + math.sin(t) * 0.06;
                            // Posição em fração do ecrã + pequeno balanço (dx, dy).
                            return Positioned(
                              left: spec.x * width + dx,
                              top: spec.y * height + dy,
                              // Meio transparentes para não competirem com o formulário.
                              child: Opacity(
                                opacity: 0.55,
                                child: Transform.rotate(angle: rotation, child: _card(spec)),
                              ),
                            );
                          }),
                      ],
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
