import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:scaled_app/scaled_app.dart';
import 'controllers/shared/auth_controller.dart';
import 'screens/shared/splash_screen.dart';
import 'services/shared/api_http_client.dart';
import 'services/shared/app_polling_manager.dart';
import 'services/shared/polling_lifecycle_helper.dart';
import 'theme/app_colors.dart';
import 'utils/app_scale_config.dart';

Future<void> main() async {
  ScaledWidgetsFlutterBinding.ensureInitialized(
    scaleFactor: AppScaleConfig.scaleFactor,
  );

  await dotenv.load(fileName: '.env', isOptional: true);
  // Escolhe o endereço da API que responde (o do .env ou, em alternativa, o do
  // próprio computador), para correr no PC sem mudar o .env.
  await ApiHttpClient.resolveBaseUrl();

  final authController = AuthController();

  runApp(TcgCompanionApp(authController: authController));
}

class TcgCompanionApp extends StatefulWidget {
  final AuthController authController;

  const TcgCompanionApp({
    super.key,
    required this.authController,
  });

  @override
  State<TcgCompanionApp> createState() => _TcgCompanionAppState();
}

class _TcgCompanionAppState extends State<TcgCompanionApp> {
  static const String _globalAppPollKey = 'global_app_state';

  @override
  void initState() {
    super.initState();
    PollingLifecycleHelper.instance.attach();
    widget.authController.addListener(_onAuthStateChanged);
    _syncGlobalAppPolling();
  }

  void _onAuthStateChanged() {
    _syncGlobalAppPolling();
  }

  void _syncGlobalAppPolling() {
    if (!widget.authController.isAuthenticated) {
      AppPollingManager.instance.removeAppCallback(_globalAppPollKey);
      return;
    }

    AppPollingManager.instance.setAppCallback(
      _globalAppPollKey,
      () async {
        // Atualização geral silenciosa de 8 em 8 segundos enquanto autenticado.
        // Mantém sem isLoading para evitar flicker na interface.
      },
      autoStart: true,
    );
  }

  @override
  void dispose() {
    widget.authController.removeListener(_onAuthStateChanged);
    AppPollingManager.instance.removeAppCallback(_globalAppPollKey);
    PollingLifecycleHelper.instance.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TCG Matchmaking & Discovery',
      debugShowCheckedModeBanner: false,
      theme: AppColors.darkTheme,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).scale().copyWith(
                textScaler: const TextScaler.linear(1.0),
              ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: SplashScreen(authController: widget.authController),
    );
  }
}