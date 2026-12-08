import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tc_matcher/data/tutorial_steps_mock.dart';
import 'package:tc_matcher/screens/tutorial_screen.dart';

void main() {
  Future<void> pumpTutorial(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: TutorialScreen()));
    await tester.pumpAndSettle();
  }

  testWidgets('mostra o primeiro passo com o texto de Descobrir', (
    tester,
  ) async {
    await pumpTutorial(tester);

    expect(find.text(tutorialSteps.first.title), findsOneWidget);
    expect(find.text('Seguinte'), findsOneWidget);
  });

  testWidgets('percorre todos os passos e chega a "Tudo pronto!"', (
    tester,
  ) async {
    await pumpTutorial(tester);

    for (var i = 0; i < tutorialSteps.length - 1; i++) {
      await tester.tap(find.text('Seguinte'));
      await tester.pumpAndSettle();
      expect(find.text(tutorialSteps[i + 1].title), findsOneWidget);
    }

    expect(find.text('Concluir'), findsOneWidget);
    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();

    expect(find.text('Tudo pronto!'), findsOneWidget);
    expect(find.text('Criar conta'), findsOneWidget);
  });

  testWidgets('"Voltar" regressa ao passo anterior', (tester) async {
    await pumpTutorial(tester);

    await tester.tap(find.text('Seguinte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voltar'));
    await tester.pumpAndSettle();

    expect(find.text(tutorialSteps.first.title), findsOneWidget);
  });
}
