// Formulário de registo de jogador.
import 'package:flutter/material.dart';
import '../../../controllers/shared/auth_controller.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/auth_validators.dart';
import 'auth_logo.dart';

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
  });

  InputDecoration _decoration(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 15),
        filled: true,
        fillColor: AppColors.surfaceLight,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: authController,
      builder: (_, _) => Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: AuthLogo(fallbackIcon: Icons.person_add_alt_1_rounded)),
            const SizedBox(height: 28),
            TextFormField(
              controller: nameController,
              style: const TextStyle(color: Colors.white),
              validator: (v) => AuthValidators.requiredField(v, 'Please enter your name.'),
              decoration: _decoration('Name'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(color: Colors.white),
              validator: AuthValidators.email,
              decoration: _decoration('Email'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: passwordController,
              obscureText: true,
              style: const TextStyle(color: Colors.white),
              validator: (v) => AuthValidators.requiredField(v, 'Please enter a password.'),
              decoration: _decoration('Password'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: confirmPasswordController,
              obscureText: true,
              style: const TextStyle(color: Colors.white),
              validator: (v) => AuthValidators.confirmPassword(v, passwordController.text),
              decoration: _decoration('Confirm Password'),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(
                onTap: authController.isLoading ? null : onRegisterStore,
                child: const Padding(
                  padding: EdgeInsets.only(left: 8, top: 2, bottom: 2),
                  child: Text(
                    'Register as Store!',
                    style: TextStyle(
                      color: AppColors.accentCyan,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 46,
              child: ElevatedButton(
                onPressed: authController.isLoading ? null : onRegister,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPurple,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                ),
                child: authController.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Register', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}