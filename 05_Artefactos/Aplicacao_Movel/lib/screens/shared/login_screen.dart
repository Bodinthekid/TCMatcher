// Ecrã de login. Depois de autenticar, abre a área do tipo de conta
// (MainShell para jogadores, StoreShellScreen para lojas).
// Visual: fundo sólido com cartas a flutuar, formulário num cartão, abanão +
// vibração quando o login falha e transição suave quando entra.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../controllers/shared/auth_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shared/auth/auth_ui.dart';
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

  /// Incrementa a cada falha para o formulário abanar.
  int _shakeCount = 0;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _authController.dispose();
    super.dispose();
  }

  /// Erro: vibração forte, o cartão abana e aparece a mensagem do servidor.
  void _showError(String message) {
    HapticFeedback.heavyImpact();
    setState(() => _shakeCount++);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.errorRed),
    );
  }

  Future<void> _onLoginPressed() async {
    if (_authController.isLoading) return;
    // Campos inválidos: não envia nada ao servidor, só avisa (vibra e abana).
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.mediumImpact();
      setState(() => _shakeCount++);
      return;
    }
    // Fecha o teclado antes de enviar o pedido.
    FocusScope.of(context).unfocus();

    // POST /api/users/login; em caso de sucesso o token fica guardado na sessão.
    final success = await _authController.loginUser(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (!success) {
      return _showError(_authController.errorMessage ?? 'Login failed.');
    }

    // Abre a área certa conforme o tipo de conta devolvido pelo servidor.
    final destination = switch (_authController.accountType) {
      'STORE' => const StoreShellScreen(),
      'PLAYER' => const MainShell(),
      _ => null,
    };
    if (destination == null) return _showError('Unknown account type.');

    HapticFeedback.lightImpact();
    // Entrada suave na app (fade + ligeiro zoom) em vez de um corte seco
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => destination,
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 1.04, end: 1).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _authController,
      // AutofillGroup: permite ao telemóvel sugerir o email/password guardados.
      builder: (_, _) => AuthScaffold(
        child: AutofillGroup(
          child: LoginFormBody(
            formKey: _formKey,
            emailController: _emailController,
            passwordController: _passwordController,
            isSubmitting: _authController.isLoading,
            shakeTrigger: _shakeCount,
            onLoginTap: _onLoginPressed,
            onRegisterTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RegisterPlayerScreen()),
            ),
          ),
        ),
      ),
    );
  }
}
