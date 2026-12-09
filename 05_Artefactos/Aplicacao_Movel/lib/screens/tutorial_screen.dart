import 'package:flutter/material.dart';

import '../data/tutorial_steps_mock.dart';
import '../theme/app_colors.dart';
import '../widgets/tutorial/tutorial_done_view.dart';
import '../widgets/tutorial/tutorial_stage.dart';
import 'account_type_screen.dart';

class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key});

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  int _step = 0; // em que passo do tutorial estamos
  bool _finished = false; // true quando o tutorial acabou

  // Fecha o tutorial e volta ao login
  void _close() {
    Navigator.of(context).pop();
  }

  // Avança um passo; se era o último, mostra o ecrã final
  void _next() {
    setState(() {
      if (_step == tutorialSteps.length - 1) {
        _finished = true;
      } else {
        _step++;
      }
    });
  }

  // Recua um passo; se estamos no primeiro, fecha
  void _back() {
    if (_step == 0) {
      _close();
    } else {
      setState(() {
        _step--;
      });
    }
  }

  // Vai para a criação de conta
  void _createAccount() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const AccountTypeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget content;

    if (_finished) {
      content = TutorialDoneView(
        onCreateAccount: _createAccount,
        onHaveAccount: _close,
      );
    } else {
      content = TutorialStage(
        data: tutorialSteps[_step],
        step: _step,
        total: tutorialSteps.length,
        onSkip: _close,
        onBack: _back,
        onNext: _next,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: content,
    );
  }
}
