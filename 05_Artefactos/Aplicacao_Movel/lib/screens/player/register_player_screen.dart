// Registo de conta de jogador. Valida o formulário e chama POST /api/users/register.
// Visual igual ao login: fundo sólido com cartas a flutuar, formulário num cartão,
// abanão + vibração quando há erro.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../controllers/shared/auth_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shared/auth/auth_ui.dart';
import '../../widgets/shared/auth/register_player_form.dart';
import '../shared/login_screen.dart';
import '../store/register_store_screen.dart';

class RegisterPlayerScreen extends StatefulWidget {
  const RegisterPlayerScreen({super.key});

  @override
  State<RegisterPlayerScreen> createState() => _RegisterPlayerScreenState();
}

class _RegisterPlayerScreenState extends State<RegisterPlayerScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final AuthController _authController = AuthController();

  /// Incrementa a cada erro para o formulário abanar.
  int _shakeCount = 0;

  /// Feedback de erro comum: vibração forte + abanão do cartão.
  void _feedbackError() {
    HapticFeedback.heavyImpact();
    setState(() => _shakeCount++);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _authController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    // Ignora toques repetidos enquanto o pedido está em curso.
    if (_authController.isLoading) return;
    // Campos inválidos: avisa sem chamar o servidor.
    if (!_formKey.currentState!.validate()) {
      _feedbackError();
      return;
    }
    FocusScope.of(context).unfocus();
    final success = await _authController.registerPlayer(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
    );
    if (!mounted) return;

    if (success) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account created successfully!')),
      );
      // Conta criada: volta ao login e limpa o histórico de ecrãs (não dá para "voltar" ao registo).
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } else {
      _feedbackError();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_authController.errorMessage ?? 'Registration failed.'),
          backgroundColor: AppColors.errorRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mesmo fundo e estrutura do login, com seta para voltar ao ecrã anterior.
    return AuthScaffold(
      showBack: true,
      child: AutofillGroup(
        child: RegisterPlayerForm(
          formKey: _formKey,
          nameController: _nameController,
          emailController: _emailController,
          passwordController: _passwordController,
          confirmPasswordController: _confirmPasswordController,
          authController: _authController,
          onRegister: _handleRegister,
          onBack: () => Navigator.pop(context),
          shakeTrigger: _shakeCount,
          onRegisterStore: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const RegisterStoreScreen()),
          ),
        ),
      ),
    );
  }
}