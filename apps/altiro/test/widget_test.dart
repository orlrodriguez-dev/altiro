import 'package:flutter_test/flutter_test.dart';

import 'package:altiro/main.dart';

void main() {
  testWidgets('Muestra estado de conexión con Firebase', (tester) async {
    await tester.pumpWidget(const AltiroApp(projectId: 'altiro-staging'));
    expect(find.text('Firebase conectado: altiro-staging'), findsOneWidget);
  });

  testWidgets('Muestra error si Firebase falla', (tester) async {
    await tester.pumpWidget(const AltiroApp(error: 'fallo'));
    expect(find.textContaining('Error de Firebase'), findsOneWidget);
  });
}
