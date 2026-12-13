// Ecrã de login. Depois de autenticar, abre a área do tipo de conta
// (MainShell para jogadores, StoreShellScreen para lojas).
import 'package:flutter/material.dart';
import '../../controllers/shared/auth_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shared/auth/login_form_body.dart';
import '../player/main_shell.dart';
import '../player/register_player_screen.dart';
import '../store/store_shell_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authController = AuthController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _authController.dispose();
    super.dispose();
  }

  void _showError(String message) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );

  Future<void> _onLoginPressed() async {
    if (_authController.isLoading || !_formKey.currentState!.validate()) return;
    final success = await _authController.loginUser(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (!success) {
      return _showError(_authController.errorMessage ?? 'Login failed.');
    }

    final destination = switch (_authController.accountType) {
      'STORE' => const StoreShellScreen(),
      'PLAYER' => const MainShell(),
      _ => null,
    };
    if (destination == null) return _showError('Unknown account type.');

    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => destination));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _authController,
      builder: (_, _) => Scaffold(
        appBar: AppBar(backgroundColor: AppColors.background, elevation: 0),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: LoginFormBody(
              formKey: _formKey,
              emailController: _emailController,
              passwordController: _passwordController,
              isSubmitting: _authController.isLoading,
              onLoginTap: _onLoginPressed,
              onRegisterTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RegisterPlayerScreen()),
              ),
            ),
          ),
        ),
      ),
    );
  }
}