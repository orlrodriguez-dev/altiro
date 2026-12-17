import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:altiro/core/di/app_repositories.dart';
import 'package:altiro/features/auth/data/in_memory_auth_repository.dart';
import 'package:altiro/features/auth/domain/auth_repository.dart';
import 'package:altiro/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Widget buildAuthenticatedApp({AuthUser? user}) {
    final auth = InMemoryAuthRepository(
      initialUser:
          user ??
          const AuthUser(
            uid: 'uid-test',
            email: 'test@altiro.cl',
            displayName: 'Comensal Test',
          ),
    );
    return AltiroApp(
      projectId: 'altiro-staging',
      authRepository: auth,
      repositoriesBuilder: (_) => AppRepositories.inMemory(),
    );
  }

  testWidgets('Acceso y Registro: validaciones inline y creación de cuenta', (
    tester,
  ) async {
    final auth = InMemoryAuthRepository();
    await tester.pumpWidget(
      AltiroApp(
        projectId: 'altiro-staging',
        authRepository: auth,
        repositoriesBuilder: (_) => AppRepositories.inMemory(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('¡Bienvenido a altiro!'), findsOneWidget);

    // Cambiar a modo registro
    await tester.ensureVisible(find.byKey(const Key('auth-mode-toggle')));
    await tester.tap(find.byKey(const Key('auth-mode-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Crea tu cuenta'), findsOneWidget);

    // Enviar vacío debe mostrar validaciones inline
    await tester.ensureVisible(find.byKey(const Key('auth-submit-btn')));
    await tester.tap(find.byKey(const Key('auth-submit-btn')));
    await tester.pump();
    expect(
      find.text('Ingresa tu nombre (mínimo 2 caracteres).'),
      findsOneWidget,
    );

    // Completar datos válidos y entrar al shell
    await tester.enterText(find.byKey(const Key('auth-name-input')), 'Camila');
    await tester.enterText(
      find.byKey(const Key('auth-email-input')),
      'camila@altiro.cl',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password-input')),
      '123456',
    );
    await tester.ensureVisible(find.byKey(const Key('auth-submit-btn')));
    await tester.tap(find.byKey(const Key('auth-submit-btn')));
    await tester.pumpAndSettle();

    expect(find.text('¿Qué te gustaría comer hoy?'), findsOneWidget);
    auth.dispose();
  });

  testWidgets('Renderiza inicio y descubrimiento con filtros y mapa', (
    tester,
  ) async {
    await tester.pumpWidget(buildAuthenticatedApp());
    await tester.pumpAndSettle();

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
    await tester.pumpWidget(buildAuthenticatedApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Ver menú').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver menú').first);
    await tester.pumpAndSettle();
    expect(find.text('Carta de Burger Master'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('add-product-b1')));
    await tester.tap(find.byKey(const Key('add-product-b1')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('continue-checkout-btn')));
    await tester.tap(find.byKey(const Key('continue-checkout-btn')));
    await tester.pumpAndSettle();
    expect(find.text('Confirma tu reserva'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('checkout-terms-checkbox')));
    await tester.tap(find.byKey(const Key('checkout-terms-checkbox')));
    await tester.pump();

    await tester.ensureVisible(find.byKey(const Key('checkout-confirm-btn')));
    await tester.tap(find.byKey(const Key('checkout-confirm-btn')));
    await tester.pumpAndSettle();
    expect(find.text('¡Reserva confirmada!'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('confirmation-track-btn')));
    await tester.tap(find.byKey(const Key('confirmation-track-btn')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pedido #ALT-'), findsOneWidget);
    expect(find.text('Pedido confirmado'), findsOneWidget);
  });

  testWidgets('Mi perfil: modo lectura, edición validada y cierre de sesión', (
    tester,
  ) async {
    await tester.pumpWidget(buildAuthenticatedApp());
    await tester.pumpAndSettle();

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

    await tester.ensureVisible(find.byKey(const Key('profile-signout-btn')));
    await tester.tap(find.byKey(const Key('profile-signout-btn')));
    await tester.pumpAndSettle();

    expect(find.text('¡Bienvenido a altiro!'), findsOneWidget);
  });

  testWidgets('Muestra error si Firebase falla al inicializar', (tester) async {
    await tester.pumpWidget(const AltiroApp(error: 'fallo'));
    expect(find.textContaining('Error de Firebase'), findsOneWidget);
  });
}
