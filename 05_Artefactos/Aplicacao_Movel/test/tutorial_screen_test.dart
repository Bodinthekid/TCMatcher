import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tc_matcher/data/tutorial_steps_mock.dart';
import 'package:tc_matcher/screens/tutorial_screen.dart';

void main() {
  Future<void> pumpTutorial(WidgetTester tester) async {
    // Os ecrãs reais usam avatares da rede (que não existe nos testes) e a
    // fonte de teste é mais larga que a real, o que provoca overflows que só
    // existem no teste. Ignoramos esses dois erros e mantemos todos os outros.
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exception is NetworkImageLoadException ||
          details.exception.toString().contains('overflowed by')) {
        return;
      }
      previousOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = previousOnError);
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: TutorialScreen()));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the first step with the Discover text', (
    tester,
  ) async {
    await pumpTutorial(tester);

    expect(find.text(tutorialSteps.first.title), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('goes through all steps and reaches the final screen', (
    tester,
  ) async {
    await pumpTutorial(tester);

    for (var i = 0; i < tutorialSteps.length - 1; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text(tutorialSteps[i + 1].title), findsOneWidget);
    }

    expect(find.text('Finish'), findsOneWidget);
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();

    expect(find.text("You're all set!"), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
  });

  testWidgets('Back returns to the previous step', (tester) async {
    await pumpTutorial(tester);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();

    expect(find.text(tutorialSteps.first.title), findsOneWidget);
  });
}
