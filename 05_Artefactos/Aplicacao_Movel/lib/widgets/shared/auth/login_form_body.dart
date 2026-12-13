// Formulário de login (email e password).
import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/auth_validators.dart';
import 'auth_logo.dart';

class LoginFormBody extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool isSubmitting;
  final VoidCallback onLoginTap;
  final VoidCallback onRegisterTap;

  const LoginFormBody({
    super.key,
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.isSubmitting,
    required this.onLoginTap,
    required this.onRegisterTap,
  });

  InputDecoration _fieldDecoration(String hint) => InputDecoration(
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
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Image.asset(
              'assets/images/logo2.png',
              height: 70,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const AuthLogo(fallbackIcon: Icons.style_rounded),
            ),
          ),
          const SizedBox(height: 36),
          TextFormField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(color: Colors.white),
            validator: AuthValidators.email,
            decoration: _fieldDecoration('Email'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: passwordController,
            obscureText: true,
            style: const TextStyle(color: Colors.white),
            validator: (v) => AuthValidators.requiredField(v, 'Please enter your password.'),
            decoration: _fieldDecoration('Password'),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: isSubmitting ? null : onRegisterTap,
              child: const Padding(
                padding: EdgeInsets.only(left: 8, top: 2, bottom: 2),
                child: Text.rich(
                  TextSpan(
                    text: "Still don't have an account? ",
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    children: [
                      TextSpan(
                        text: 'Register!',
                        style: TextStyle(color: AppColors.accentCyan, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: SizedBox(
              width: 150,
              height: 46,
              child: ElevatedButton(
                onPressed: isSubmitting ? null : onLoginTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPurple,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                ),
                child: isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Login', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}