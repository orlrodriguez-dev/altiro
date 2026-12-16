import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    runApp(AltiroApp(projectId: Firebase.app().options.projectId));
  } catch (e, st) {
    debugPrint('Error al inicializar Firebase: $e\n$st');
    runApp(AltiroApp(error: e.toString()));
  }
}

/// Raíz temporal: solo verifica la conexión con Firebase.
/// Se reemplazará por las pantallas reales de altiro.
class AltiroApp extends StatelessWidget {
  const AltiroApp({super.key, this.projectId, this.error});

  final String? projectId;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final ok = error == null;
    return MaterialApp(
      title: 'altiro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF369C4A)),
      ),
      home: Scaffold(
        body: Center(
          child: Text(
            ok ? 'Firebase conectado: $projectId' : 'Error de Firebase: $error',
            key: const Key('firebase-status'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: ok ? const Color(0xFF216B37) : const Color(0xFFF0442D),
            ),
          ),
        ),
      ),
    );
  }
}
