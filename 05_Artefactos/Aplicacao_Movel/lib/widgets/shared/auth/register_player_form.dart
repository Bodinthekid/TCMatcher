// Formulário de registo de jogador, com o mesmo visual do login
// (cartão sólido, campos com ícone, botão roxo, entrada em sequência e abanão no erro).
import 'package:flutter/material.dart';
import '../../../controllers/shared/auth_controller.dart';
import '../../../utils/auth_validators.dart';
import 'auth_logo.dart';
import 'auth_ui.dart';

class RegisterPlayerForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final AuthController authController;
  final VoidCallback onRegister;
  final VoidCallback onBack;
  final VoidCallback onRegisterStore;

  /// Cada vez que este número muda, o cartão abana (ex.: campos inválidos).
  final int shakeTrigger;

  const RegisterPlayerForm({
    super.key,
    required this.formKey,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.authController,
    required this.onRegister,
    required this.onBack,
    required this.onRegisterStore,
    this.shakeTrigger = 0,
  });

  @override
  Widget build(BuildContext context) {
    // Redesenha quando o AuthController muda (ex.: começa/acaba o pedido de registo),
    // para o botão mostrar o carregamento e os links ficarem desativados.
    return ListenableBuilder(
      listenable: authController,
      builder: (_, _) {
        final loading = authController.isLoading;
        return Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthAppear(
                child: Center(
                  child: Image.asset(
                    'assets/images/logo2.png',
                    height: 64,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) =>
                        const AuthLogo(fallbackIcon: Icons.person_add_alt_1_rounded),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              // Cartão com os campos: entra a seguir ao logótipo e abana no erro.
              AuthAppear(
                delay: const Duration(milliseconds: 180),
                child: AuthShake(
                  trigger: shakeTrigger,
                  child: AuthCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AuthTextInput(
                          controller: nameController,
                          hint: 'Name',
                          icon: Icons.person_outline_rounded,
                          autofillHints: const [AutofillHints.name],
                          validator: (v) => AuthValidators.requiredField(v, 'Please enter your name.'),
                        ),
                        const SizedBox(height: 12),
                        AuthTextInput(
                          controller: emailController,
                          hint: 'Email',
                          icon: Icons.mail_outline_rounded,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          validator: AuthValidators.email,
                        ),
                        const SizedBox(height: 12),
                        AuthPasswordField(
                          controller: passwordController,
                          autofillHints: const [AutofillHints.newPassword],
                          validator: (v) => AuthValidators.requiredField(v, 'Please enter a password.'),
                        ),
                        const SizedBox(height: 12),
                        AuthPasswordField(
                          controller: confirmPasswordController,
                          hint: 'Confirm Password',
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) {
                            if (!loading) onRegister();
                          },
                          // Tem de ser igual à password escrita no campo anterior.
                          validator: (v) => AuthValidators.confirmPassword(v, passwordController.text),
                        ),
                        const SizedBox(height: 22),
                        AuthPrimaryButton(label: 'Create account', isLoading: loading, onTap: onRegister),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              // Links por baixo do cartão (os últimos a aparecer).
              AuthAppear(
                delay: const Duration(milliseconds: 360),
                child: Column(
                  children: [
                    AuthLinkText(
                      text: 'Own a store? ',
                      highlight: 'Register as Store!',
                      onTap: loading ? null : onRegisterStore,
                    ),
                    AuthLinkText(
                      text: 'Already have an account? ',
                      highlight: 'Log in',
                      onTap: loading ? null : onBack,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
