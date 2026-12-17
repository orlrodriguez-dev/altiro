import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:altiro_kds/features/auth/data/in_memory_kds_auth_repository.dart';
import 'package:altiro_kds/features/auth/domain/kds_auth_repository.dart';
import 'package:altiro_kds/features/kitchen/data/in_memory_kds_repository.dart';
import 'package:altiro_kds/features/kitchen/domain/kds_models.dart';
import 'package:altiro_kds/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Muestra acceso de cocina cuando no hay sesión', (tester) async {
    final auth = InMemoryKdsAuthRepository();
    await tester.pumpWidget(
      AltiroKdsApp(
        projectId: 'altiro-staging',
        authRepository: auth,
        kdsRepositoryBuilder: (_) => InMemoryKdsRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('altiro KDS'), findsOneWidget);
    expect(find.text('Acceso de cocina'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('kds-email-input')),
      'cocina@burger.cl',
    );
    await tester.enterText(
      find.byKey(const Key('kds-password-input')),
      '123456',
    );
    await tester.tap(find.byKey(const Key('kds-login-btn')));
    await tester.pumpAndSettle();

    expect(find.text('Comandas · Burger Master'), findsOneWidget);
    auth.dispose();
  });

  testWidgets(
    'KDS avanza comanda por estados (Iniciar -> Listo -> Entregado) y retira de cola',
    (tester) async {
      final auth = InMemoryKdsAuthRepository(
        initialUser: const KdsAuthUser(
          uid: 'kitchen-1',
          email: 'cocina@burger.cl',
        ),
      );
      final ticket = KdsTicket(
        docId: 'ALT-1027',
        orderCode: '#ALT-1027',
        restaurantId: 'burger',
        arrivalTime: '13:15',
        startTargetTime: '12:55',
        isPickup: false,
        partySize: 2,
        guestNames: const ['Persona 1', 'Persona 2'],
        items: const [
          KdsTicketItem(
            name: 'Hamburguesa clásica',
            quantity: 1,
            personIndex: 0,
            note: 'Sin cebolla',
          ),
          KdsTicketItem(
            name: 'Papas fritas',
            quantity: 1,
            personIndex: 1,
          ),
        ],
        status: KdsTicketStatus.confirmed,
        createdAt: DateTime(2026, 12, 17, 12, 40),
      );

      await tester.pumpWidget(
        AltiroKdsApp(
          projectId: 'altiro-staging',
          authRepository: auth,
          kdsRepositoryBuilder: (_) => InMemoryKdsRepository(tickets: [ticket]),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('#ALT-1027'), findsOneWidget);
      expect(find.text('Sin cebolla'), findsOneWidget);
      expect(find.text('Iniciar preparación'), findsOneWidget);

      // 1. Iniciar preparación
      await tester.ensureVisible(find.byKey(const Key('kds-action-ALT-1027')));
      await tester.tap(find.byKey(const Key('kds-action-ALT-1027')));
      await tester.pumpAndSettle();
      expect(find.text('Marcar pedido listo'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // 2. Marcar pedido listo
      await tester.tap(find.byKey(const Key('kds-action-ALT-1027')));
      await tester.pumpAndSettle();
      expect(find.text('Confirmar entrega'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // 3. Confirmar entrega -> sale de la cola activa
      await tester.tap(find.byKey(const Key('kds-action-ALT-1027')));
      await tester.pumpAndSettle();
      expect(find.text('No hay comandas pagadas pendientes'), findsOneWidget);

      // 4. Botón Actualizar funciona sin errores
      await tester.tap(find.byKey(const Key('kds-refresh-btn')));
      await tester.pumpAndSettle();
      expect(find.text('0 pendientes'), findsOneWidget);

      auth.dispose();
    },
  );
}
