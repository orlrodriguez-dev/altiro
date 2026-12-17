import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:altiro/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Renderiza inicio y descubrimiento con filtros y lista', (
    tester,
  ) async {
    await tester.pumpWidget(const AltiroApp(projectId: 'altiro-staging'));

    expect(find.text('altiro'), findsOneWidget);
    expect(find.text('¿Qué te gustaría comer hoy?'), findsOneWidget);
    expect(find.text('Burger Master'), findsOneWidget);
    expect(find.text('La Picada Chilena'), findsOneWidget);
    expect(find.text('Pizza de Barrio'), findsOneWidget);

    // Filtrar por chip "pizza"
    await tester.tap(find.text('pizza'));
    await tester.pump();
    expect(find.text('Pizza de Barrio'), findsOneWidget);
    expect(find.text('Burger Master'), findsNothing);

    // Cambiar a vista de mapa
    await tester.tap(find.byKey(const Key('view-switch-map')));
    await tester.pump();
    expect(find.text('Ver ruta'), findsOneWidget);
  });

  testWidgets('Muestra error si Firebase falla al inicializar', (tester) async {
    await tester.pumpWidget(const AltiroApp(error: 'fallo'));
    expect(find.textContaining('Error de Firebase'), findsOneWidget);
  });
}
