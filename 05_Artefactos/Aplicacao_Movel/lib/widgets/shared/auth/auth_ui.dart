// Peças visuais comuns aos ecrãs de entrada (login, registo de jogador e de loja):
// - AuthScaffold: fundo sólido da app com as cartas a flutuar e botão de voltar;
// - AuthCard: cartão sólido onde ficam os campos;
// - authFieldDecoration / AuthPasswordField: campos com ícone e contorno ciano;
// - AuthPrimaryButton: botão roxo que encolhe ao tocar e mostra o carregamento;
// - AuthAppear: entrada com fade + deslize (com atraso, para entrar em sequência);
// - AuthShake: abana o conteúdo sempre que o número "trigger" muda.
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import 'floating_cards_background.dart';

/// Estrutura dos ecrãs de entrada.
class AuthScaffold extends StatelessWidget {
  final Widget child;
  final bool showBack;

  const AuthScaffold({super.key, required this.child, this.showBack = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      // Camadas: 1) cartas animadas por trás; 2) conteúdo centrado e com scroll
      // (para o teclado não tapar os campos); 3) seta de voltar no canto.
      body: Stack(
        children: [
          const Positioned.fill(child: FloatingCardsBackground()),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(26, 24, 26, 24),
                child: child,
              ),
            ),
          ),
          if (showBack)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Cartão sólido (cor de superfície da app) que agrupa os campos.
class AuthCard extends StatelessWidget {
  final Widget child;

  const AuthCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 30, offset: Offset(0, 14)),
        ],
      ),
      child: child,
    );
  }
}

/// Decoração dos campos de texto dos ecrãs de entrada.
InputDecoration authFieldDecoration(String hint, IconData icon, {Widget? suffix}) {
  // Mesmo formato de contorno para todos os estados, só muda a cor/espessura:
  // normal = cinzento, selecionado = ciano, erro = vermelho.
  OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 15),
    prefixIcon: Icon(icon, color: AppColors.textSecondary, size: 20),
    suffixIcon: suffix,
    filled: true,
    fillColor: AppColors.background,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    enabledBorder: border(AppColors.cardBorder),
    focusedBorder: border(AppColors.accentCyan, 1.6),
    errorBorder: border(AppColors.errorRed),
    focusedErrorBorder: border(AppColors.errorRed, 1.6),
    errorStyle: const TextStyle(color: AppColors.errorRed),
  );
}

/// Campo de texto normal com o estilo dos ecrãs de entrada.
class AuthTextInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final String? Function(String?)? validator;

  const AuthTextInput({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      style: const TextStyle(color: Colors.white),
      cursorColor: AppColors.accentCyan,
      validator: validator,
      decoration: authFieldDecoration(hint, icon),
    );
  }
}

/// Campo de password com botão para mostrar / esconder.
class AuthPasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final String? Function(String?)? validator;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;

  const AuthPasswordField({
    super.key,
    required this.controller,
    this.hint = 'Password',
    this.validator,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.autofillHints,
  });

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  // true = mostra pontos; o botão do olho troca entre esconder e mostrar.
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      onFieldSubmitted: widget.onSubmitted,
      style: const TextStyle(color: Colors.white),
      cursorColor: AppColors.accentCyan,
      validator: widget.validator,
      decoration: authFieldDecoration(
        widget.hint,
        Icons.lock_outline_rounded,
        suffix: IconButton(
          tooltip: _obscure ? 'Show password' : 'Hide password',
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(
            _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            color: AppColors.textSecondary,
            size: 20,
          ),
        ),
      ),
    );
  }
}

/// Botão principal (roxo sólido da app) que encolhe um pouco ao carregar.
class AuthPrimaryButton extends StatefulWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onTap;

  const AuthPrimaryButton({super.key, required this.label, required this.isLoading, required this.onTap});

  @override
  State<AuthPrimaryButton> createState() => _AuthPrimaryButtonState();
}

class _AuthPrimaryButtonState extends State<AuthPrimaryButton> {
  // Enquanto o dedo está em cima do botão: encolhe e a sombra diminui.
  bool _pressed = false;

  void _setPressed(bool value) {
    // A carregar (pedido em curso) o botão não reage, para não enviar duas vezes.
    if (widget.isLoading) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    // GestureDetector em vez de ElevatedButton para controlar a animação de
    // "carregar" (onTapDown/onTapUp) e o visual sólido sem o efeito do Material.
    return GestureDetector(
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.isLoading ? null : widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1,
        duration: const Duration(milliseconds: 120),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.isLoading
                ? AppColors.primaryPurple.withValues(alpha: 0.7)
                : AppColors.primaryPurple,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryPurple.withValues(alpha: _pressed ? 0.2 : 0.35),
                blurRadius: _pressed ? 8 : 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: widget.isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                )
              : Text(
                  widget.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Link de texto com uma parte destacada a ciano (ex.: "Already have an account? Log in").
class AuthLinkText extends StatelessWidget {
  final String text;
  final String highlight;
  final VoidCallback? onTap;

  const AuthLinkText({super.key, required this.text, required this.highlight, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          child: Text.rich(
            TextSpan(
              text: text,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
              children: [
                TextSpan(
                  text: highlight,
                  style: const TextStyle(color: AppColors.accentCyan, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Faz o filho aparecer com fade + deslize, depois de [delay].
class AuthAppear extends StatefulWidget {
  final Widget child;
  final Duration delay;

  const AuthAppear({super.key, required this.child, this.delay = Duration.zero});

  @override
  State<AuthAppear> createState() => _AuthAppearState();
}

class _AuthAppearState extends State<AuthAppear> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  late final Animation<double> _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    // Espera o atraso e só depois anima: dá o efeito de entrada em sequência.
    // O "mounted" evita animar se o ecrã já tiver sido fechado entretanto.
    Future.delayed(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(_curve),
        child: widget.child,
      ),
    );
  }
}

/// Abana o filho na horizontal sempre que [trigger] muda (ex.: erro no formulário).
class AuthShake extends StatefulWidget {
  final int trigger;
  final Widget child;

  const AuthShake({super.key, required this.trigger, required this.child});

  @override
  State<AuthShake> createState() => _AuthShakeState();
}

class _AuthShakeState extends State<AuthShake> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
  );

  // O ecrã incrementa "trigger" quando há erro; ao detetar a mudança,
  // a animação recomeça do zero.
  @override
  void didUpdateWidget(covariant AuthShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // Oscilação que vai perdendo força: sin(...) dá 3 idas e voltas e
        // (1 - v) reduz a amplitude até 0 no fim (máximo de 12 px).
        final v = _controller.value;
        final dx = math.sin(v * math.pi * 6) * 12 * (1 - v);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}
