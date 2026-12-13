// Registo de conta de loja (nome, morada, contactos). Chama POST /api/users/register
// com account_type = STORE.
import 'package:flutter/material.dart';
import '../../controllers/shared/auth_controller.dart';
import '../../theme/app_colors.dart';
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
    if (!_formKey.currentState!.validate()) return;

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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Store account created successfully!')),
      );
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_authController.errorMessage ?? 'Error registering store.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(''),
        centerTitle: true,
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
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
          ),
        ),
      ),
    );
  }
}
