import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:altiro_partners/features/auth/data/in_memory_partners_auth_repository.dart';
import 'package:altiro_partners/features/auth/domain/partners_auth_repository.dart';
import 'package:altiro_partners/features/dashboard/data/in_memory_partners_repository.dart';
import 'package:altiro_partners/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Registro empresarial en Partners ingresa al panel del local', (
    tester,
  ) async {
    final auth = InMemoryPartnersAuthRepository();
    await tester.pumpWidget(
      AltiroPartnersApp(
        projectId: 'altiro-staging',
        authRepository: auth,
        partnersRepositoryBuilder: (_) => InMemoryPartnersRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Panel de administración'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('partners-mode-toggle')));
    await tester.tap(find.byKey(const Key('partners-mode-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Registrar mi restaurante'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('partners-admin-name')),
      'Jorge',
    );
    await tester.enterText(
      find.byKey(const Key('partners-email')),
      'admin@burgermaster.cl',
    );
    await tester.enterText(
      find.byKey(const Key('partners-password')),
      '123456',
    );
    await tester.enterText(
      find.byKey(const Key('partners-rest-name')),
      'Burger Master',
    );
    await tester.enterText(
      find.byKey(const Key('partners-rest-type')),
      'Hamburguesas',
    );

    await tester.ensureVisible(find.byKey(const Key('partners-submit-btn')));
    await tester.tap(find.byKey(const Key('partners-submit-btn')));
    await tester.pumpAndSettle();

    expect(find.text('Panel de restaurante'), findsOneWidget);
    auth.dispose();
  });

  testWidgets(
    'Partners: pausa, carta, check-in y creación de cuenta cocina sin cerrar sesión',
    (tester) async {
      final auth = InMemoryPartnersAuthRepository(
        initialUser: const PartnersAuthUser(
          uid: 'admin-uid',
          email: 'admin@burgermaster.cl',
          displayName: 'Admin Local',
        ),
      );
      await tester.pumpWidget(
        AltiroPartnersApp(
          projectId: 'altiro-staging',
          authRepository: auth,
          partnersRepositoryBuilder: (_) => InMemoryPartnersRepository(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Pausar pedidos desde Resumen
      await tester.tap(find.byKey(const Key('partners-toggle-receiving')));
      await tester.pumpAndSettle();
      expect(find.text('Reanudar pedidos'), findsOneWidget);

      // 2. Ir a Carta y agregar plato en CLP
      await tester.tap(find.byKey(const Key('partners-nav-menu')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('partners-new-prod-name')),
        'Papas bravas',
      );
      await tester.enterText(
        find.byKey(const Key('partners-new-prod-price')),
        '3990',
      );
      await tester.ensureVisible(
        find.byKey(const Key('partners-add-prod-btn')),
      );
      await tester.tap(find.byKey(const Key('partners-add-prod-btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Papas bravas'), findsOneWidget);

      // 3. Ir a Reservas y registrar llegada (check-in)
      await tester.tap(find.byKey(const Key('partners-nav-orders')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('checkin-ALT-1027')));
      await tester.pumpAndSettle();
      expect(find.text('✓ Llegada registrada'), findsOneWidget);

      // 4. Ir a Equipo y crear cuenta cocina sin cerrar sesión del admin
      await tester.tap(find.byKey(const Key('partners-nav-team')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('partners-staff-name')),
        'Chef Ana',
      );
      await tester.enterText(
        find.byKey(const Key('partners-staff-email')),
        'cocina@burgermaster.cl',
      );
      await tester.enterText(
        find.byKey(const Key('partners-staff-password')),
        '123456',
      );
      await tester.ensureVisible(
        find.byKey(const Key('partners-create-staff-btn')),
      );
      await tester.tap(find.byKey(const Key('partners-create-staff-btn')));
      await tester.pumpAndSettle();

      expect(find.text('Chef Ana'), findsOneWidget);
      // Confirmar que seguimos autenticados como admin
      expect(find.text('Equipo y acceso a altiro KDS'), findsOneWidget);

      auth.dispose();
    },
  );
}
