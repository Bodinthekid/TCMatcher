// Registo de conta de loja (nome, morada, contactos). Chama POST /api/users/register
// com account_type = STORE.
// Visual igual ao login: fundo sólido com cartas a flutuar, formulário num cartão,
// abanão + vibração quando há erro.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../controllers/shared/auth_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shared/auth/auth_ui.dart';
import '../../widgets/shared/auth/register_store_form.dart';
import '../shared/login_screen.dart';

class RegisterStoreScreen extends StatefulWidget {
  const RegisterStoreScreen({super.key});

  @override
  State<RegisterStoreScreen> createState() => _RegisterStoreScreenState();
}

class _RegisterStoreScreenState extends State<RegisterStoreScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final _storeNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _postalCodeController = TextEditingController();
  final _addressController = TextEditingController();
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
    _storeNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _postalCodeController.dispose();
    _addressController.dispose();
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

    // O servidor guarda uma só morada: junta rua e código postal.
    final fullAddress =
        '${_addressController.text.trim()}, ${_postalCodeController.text.trim()}';

    final success = await _authController.registerStore(
      storeName: _storeNameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
      address: fullAddress,
    );

    if (!mounted) return;

    if (success) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Store account created successfully!')),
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
          content: Text(_authController.errorMessage ?? 'Error registering store.'),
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
        child: RegisterStoreForm(
          formKey: _formKey,
          storeNameController: _storeNameController,
          emailController: _emailController,
          passwordController: _passwordController,
          confirmPasswordController: _confirmPasswordController,
          postalCodeController: _postalCodeController,
          addressController: _addressController,
          authController: _authController,
          onRegister: _handleRegister,
          onBack: () => Navigator.pop(context),
          shakeTrigger: _shakeCount,
        ),
      ),
    );
  }
}
