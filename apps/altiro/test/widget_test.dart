import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:altiro/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Renderiza inicio y descubrimiento con filtros y mapa', (
    tester,
  ) async {
    await tester.pumpWidget(const AltiroApp(projectId: 'altiro-staging'));

    expect(find.text('altiro'), findsOneWidget);
    expect(find.text('¿Qué te gustaría comer hoy?'), findsOneWidget);
    expect(find.text('Burger Master'), findsOneWidget);

    await tester.tap(find.text('pizza'));
    await tester.pump();
    expect(find.text('Pizza de Barrio'), findsOneWidget);
    expect(find.text('Burger Master'), findsNothing);

    await tester.tap(find.byKey(const Key('view-switch-map')));
    await tester.pump();
    expect(find.text('Ver ruta'), findsOneWidget);
  });

  testWidgets('Flujo completo: carta -> carrito -> checkout -> Mis pedidos', (
    tester,
  ) async {
    await tester.pumpWidget(const AltiroApp(projectId: 'altiro-staging'));

    // Abrir menú del primer restaurante (Burger Master)
    await tester.ensureVisible(find.text('Ver menú').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver menú').first);
    await tester.pumpAndSettle();
    expect(find.text('Carta de Burger Master'), findsOneWidget);

    // Agregar producto al carrito
    await tester.ensureVisible(find.byKey(const Key('add-product-b1')));
    await tester.tap(find.byKey(const Key('add-product-b1')));
    await tester.pumpAndSettle();

    // Continuar a checkout
    await tester.ensureVisible(find.byKey(const Key('continue-checkout-btn')));
    await tester.tap(find.byKey(const Key('continue-checkout-btn')));
    await tester.pumpAndSettle();
    expect(find.text('Confirma tu reserva'), findsOneWidget);

    // Aceptar condiciones y confirmar reserva
    await tester.ensureVisible(find.byKey(const Key('checkout-terms-checkbox')));
    await tester.tap(find.byKey(const Key('checkout-terms-checkbox')));
    await tester.pump();

    await tester.ensureVisible(find.byKey(const Key('checkout-confirm-btn')));
    await tester.tap(find.byKey(const Key('checkout-confirm-btn')));
    await tester.pumpAndSettle();
    expect(find.text('¡Reserva confirmada!'), findsOneWidget);

    // Ir a seguimiento en Mis pedidos
    await tester.ensureVisible(find.byKey(const Key('confirmation-track-btn')));
    await tester.tap(find.byKey(const Key('confirmation-track-btn')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pedido #ALT-'), findsOneWidget);
    expect(find.text('Pedido confirmado'), findsOneWidget);
  });

  testWidgets('Mi perfil: modo lectura, edición validada y guardado', (
    tester,
  ) async {
    await tester.pumpWidget(const AltiroApp(projectId: 'altiro-staging'));

    await tester.tap(find.byKey(const Key('nav-profile')));
    await tester.pumpAndSettle();
    expect(find.text('Mi perfil'), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile-edit-toggle')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('profile-name-input')),
      'Orlando',
    );
    await tester.enterText(
      find.byKey(const Key('profile-email-input')),
      'orlando@altiro.cl',
    );
    await tester.enterText(
      find.byKey(const Key('profile-phone-input')),
      '+56 9 8765 4321',
    );

    await tester.ensureVisible(find.byKey(const Key('profile-save-btn')));
    await tester.tap(find.byKey(const Key('profile-save-btn')));
    await tester.pumpAndSettle();

    expect(find.text('Orlando'), findsWidgets);
    expect(find.text('orlando@altiro.cl'), findsOneWidget);
  });

  testWidgets('Muestra error si Firebase falla al inicializar', (tester) async {
    await tester.pumpWidget(const AltiroApp(error: 'fallo'));
    expect(find.textContaining('Error de Firebase'), findsOneWidget);
  });
}
