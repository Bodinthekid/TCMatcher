// Formulário de login (email e password) dentro de um cartão sólido.
// - Os elementos entram em sequência (fade + deslize) quando o ecrã abre.
// - O campo ativo ganha contorno ciano; a password tem botão para mostrar/esconder.
// - Quando o login falha, o ecrã incrementa [shakeTrigger] e o cartão abana.
import 'package:flutter/material.dart';
import '../../../utils/auth_validators.dart';
import 'auth_logo.dart';
import 'auth_ui.dart';

class LoginFormBody extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool isSubmitting;
  final VoidCallback onLoginTap;
  final VoidCallback onRegisterTap;

  /// Cada vez que este número muda, o cartão abana (ex.: password errada).
  final int shakeTrigger;

  const LoginFormBody({
    super.key,
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.isSubmitting,
    required this.onLoginTap,
    required this.onRegisterTap,
    this.shakeTrigger = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1.º a aparecer: o logótipo (se a imagem faltar, mostra o ícone de reserva).
          AuthAppear(
            child: Center(
              child: Image.asset(
                'assets/images/logo2.png',
                height: 76,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const AuthLogo(fallbackIcon: Icons.style_rounded),
              ),
            ),
          ),
          const SizedBox(height: 34),
          // 2.º: o cartão com os campos; é este que abana quando o login falha.
          AuthAppear(
            delay: const Duration(milliseconds: 180),
            child: AuthShake(
              trigger: shakeTrigger,
              child: AuthCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AuthTextInput(
                      controller: emailController,
                      hint: 'Email',
                      icon: Icons.mail_outline_rounded,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      validator: AuthValidators.email,
                    ),
                    const SizedBox(height: 14),
                    AuthPasswordField(
                      controller: passwordController,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      // "Concluído" no teclado faz login (se não houver um pedido em curso).
                      onSubmitted: (_) {
                        if (!isSubmitting) onLoginTap();
                      },
                      validator: (v) => AuthValidators.requiredField(v, 'Please enter your password.'),
                    ),
                    const SizedBox(height: 22),
                    AuthPrimaryButton(label: 'Log in', isLoading: isSubmitting, onTap: onLoginTap),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          // 3.º: o link para o registo.
          AuthAppear(
            delay: const Duration(milliseconds: 360),
            child: AuthLinkText(
              text: "Still don't have an account? ",
              highlight: 'Register!',
              onTap: isSubmitting ? null : onRegisterTap,
            ),
          ),
        ],
      ),
    );
  }
}
