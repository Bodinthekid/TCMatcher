import 'package:flutter/material.dart';

import '../data/tutorial_steps_mock.dart';
import '../theme/app_colors.dart';
import '../widgets/tutorial/tutorial_done_view.dart';
import '../widgets/tutorial/tutorial_stage.dart';
import 'account_type_screen.dart';

/// Tutorial de onboarding, aberto a partir do login. Percorre os passos de
/// [tutorialSteps] sobre ecrãs de demonstração (dados fictícios, por isso
/// funciona antes de existir conta) e termina no ecrã "Tudo pronto!".
class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key});

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  int _step = 0;
  bool _finished = false;

  void _close() => Navigator.of(context).pop();

  void _next() {
    setState(() {
      if (_step == tutorialSteps.length - 1) {
        _finished = true;
      } else {
        _step++;
      }
    });
  }

  void _back() {
    if (_step == 0) {
      _close();
    } else {
      setState(() => _step--);
    }
  }

  void _createAccount() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const AccountTypeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: _finished
            ? TutorialDoneView(
                key: const ValueKey('done'),
                onCreateAccount: _createAccount,
                onHaveAccount: _close,
              )
            : TutorialStage(
                key: ValueKey(_step),
                data: tutorialSteps[_step],
                step: _step,
                total: tutorialSteps.length,
                onSkip: _close,
                onBack: _back,
                onNext: _next,
              ),
      ),
    );
  }
}
