// Formulário de registo de loja, com o mesmo visual do login
// (cartão sólido, campos com ícone, botão roxo, entrada em sequência e abanão no erro).
import 'package:flutter/material.dart';
import '../../../controllers/shared/auth_controller.dart';
import '../../../utils/auth_validators.dart';
import 'auth_logo.dart';
import 'auth_ui.dart';

class RegisterStoreForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController storeNameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final TextEditingController postalCodeController;
  final TextEditingController addressController;
  final AuthController authController;
  final VoidCallback onRegister;
  final VoidCallback onBack;

  /// Cada vez que este número muda, o cartão abana (ex.: campos inválidos).
  final int shakeTrigger;

  const RegisterStoreForm({
    super.key,
    required this.formKey,
    required this.storeNameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.postalCodeController,
    required this.addressController,
    required this.authController,
    required this.onRegister,
    required this.onBack,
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
                    errorBuilder: (_, _, _) => const AuthLogo(fallbackIcon: Icons.storefront_rounded),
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
                          controller: storeNameController,
                          hint: 'Store Name',
                          icon: Icons.storefront_outlined,
                          autofillHints: const [AutofillHints.organizationName],
                          validator: (v) => AuthValidators.requiredField(v, 'Please enter the store name.'),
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
                          validator: (v) => AuthValidators.confirmPassword(v, passwordController.text),
                        ),
                        const SizedBox(height: 12),
                        AuthTextInput(
                          controller: postalCodeController,
                          hint: 'Postal Code (XXXX-XXX)',
                          icon: Icons.markunread_mailbox_outlined,
                          autofillHints: const [AutofillHints.postalCode],
                          // Formato português: 4 dígitos, hífen, 3 dígitos.
                          validator: AuthValidators.postalCode,
                        ),
                        const SizedBox(height: 12),
                        AuthTextInput(
                          controller: addressController,
                          hint: 'Address',
                          icon: Icons.location_on_outlined,
                          keyboardType: TextInputType.streetAddress,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.fullStreetAddress],
                          validator: (v) => AuthValidators.requiredField(v, 'Please enter the store address.'),
                        ),
                        const SizedBox(height: 22),
                        AuthPrimaryButton(label: 'Create store account', isLoading: loading, onTap: onRegister),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              // Links por baixo do cartão (os últimos a aparecer).
              AuthAppear(
                delay: const Duration(milliseconds: 360),
                child: AuthLinkText(
                  text: 'Not a store? ',
                  highlight: 'Register as Player',
                  onTap: loading ? null : onBack,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
