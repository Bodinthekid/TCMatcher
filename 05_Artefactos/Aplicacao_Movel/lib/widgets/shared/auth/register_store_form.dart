// Formulário de registo de loja.
import 'package:flutter/material.dart';
import '../../../controllers/shared/auth_controller.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/auth_validators.dart';
import 'auth_button_row.dart';
import 'auth_logo.dart';
import 'auth_text_field.dart';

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
  });

  @override
  Widget build(BuildContext context) => Form(
        key: formKey,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AuthLogo(fallbackIcon: Icons.storefront_rounded),
            const SizedBox(height: 40),
            AuthTextField(
              controller: storeNameController,
              hintText: 'Store Name',
              validator: (v) => AuthValidators.requiredField(v, 'Please enter the store name.'),
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: emailController,
              hintText: 'Email',
              keyboardType: TextInputType.emailAddress,
              validator: AuthValidators.email,
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: passwordController,
              hintText: 'Password',
              obscureText: true,
              validator: (v) => AuthValidators.requiredField(v, 'Please enter a password.'),
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: confirmPasswordController,
              hintText: 'Confirm Password',
              obscureText: true,
              validator: (v) => AuthValidators.confirmPassword(v, passwordController.text),
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: postalCodeController,
              hintText: 'Postal Code (XXXX-XXX)',
              validator: AuthValidators.postalCode,
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: addressController,
              hintText: 'Address',
              keyboardType: TextInputType.streetAddress,
              validator: (v) => AuthValidators.requiredField(v, 'Please enter the store address.'),
            ),
            const SizedBox(height: 24),
            AnimatedBuilder(
              animation: authController,
              builder: (_, _) => authController.isLoading
                  ? const CircularProgressIndicator(color: AppColors.primaryPurple)
                  : AuthButtonRow(
                      secondaryLabel: 'Back',
                      onSecondaryTap: onBack,
                      primaryLabel: 'Register',
                      onPrimaryTap: onRegister,
                      primaryFirst: false,
                    ),
            ),
          ],
        ),
      );
}
