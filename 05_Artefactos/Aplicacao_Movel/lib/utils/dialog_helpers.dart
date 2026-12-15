import 'package:flutter/foundation.dart';

/// Liberta os controladores (ex.: TextEditingController) usados num diálogo
/// ou bottom sheet só depois de a animação de fecho terminar.
///
/// Fazer `controller.dispose()` logo a seguir a `await showDialog(...)` rebenta
/// a app com "'_dependents.isEmpty': is not true", porque o diálogo ainda está
/// a ser desenhado durante a animação de saída e continua a usar os campos.
void disposeAfterDialog(Iterable<ChangeNotifier> controllers) {
  final list = List<ChangeNotifier>.of(controllers);
  Future<void>.delayed(const Duration(milliseconds: 600), () {
    for (final c in list) {
      c.dispose();
    }
  });
}
