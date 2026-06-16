import 'package:flutter_test/flutter_test.dart';
import 'package:saintlogic_lite/main.dart';

void main() {
  testWidgets('Verificar carga inicial de la app', (WidgetTester tester) async {
    // Inicializar la aplicación en modo simulación
    await tester.pumpWidget(const SaintLogicApp(isFirebaseConfigured: false));

    // Comprobar que se muestra el título "SaintLogic" del Splash Screen
    expect(find.text('SaintLogic'), findsOneWidget);
  });
}
