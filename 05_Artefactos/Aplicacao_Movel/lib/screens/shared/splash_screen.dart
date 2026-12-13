import 'package:flutter/material.dart';
import '../../controllers/shared/auth_controller.dart';
import '../../services/shared/auth_services.dart';
import 'login_screen.dart';
import '../player/main_shell.dart';
import 'onboarding_tutorial_screen.dart';
import '../store/store_shell_screen.dart';

class SplashScreen extends StatefulWidget {
  final AuthController authController;

  const SplashScreen({
    super.key,
    required this.authController,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkSessionAndNavigate();
    });
  }

  Future<void> _checkSessionAndNavigate() async {
    bool isAuthenticated = false;

    try {
      isAuthenticated = await widget.authController
          .tryAutoLogin()
          .timeout(const Duration(seconds: 5), onTimeout: () => false);
    } catch (e) {
      debugPrint('[SPLASH] Erro no tryAutoLogin: $e');
      isAuthenticated = false;
    }

    if (!mounted) return;

    // Primeira abertura do app neste telemóvel: tutorial antes do login/início.
    // (Contas de loja com sessão aberta não o veem: os passos são de jogador.)
    final isStoreSession = isAuthenticated &&
        (widget.authController.accountType ?? AuthService.currentAccountType) == 'STORE';
    if (!isStoreSession) {
      await OnboardingTutorialScreen.showIfFirstTime(context);
      if (!mounted) return;
    }

    if (!isAuthenticated) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }

    final type =
        widget.authController.accountType ?? AuthService.currentAccountType;

    if (type == 'STORE') {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const StoreShellScreen()),
      );
    } else if (type == 'PLAYER') {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainShell()),
      );
    } else {
      await widget.authController.logout();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/logo2.png',
              width: 140,
              errorBuilder: (_, _, _) => const Text('TCMatcher'),
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
