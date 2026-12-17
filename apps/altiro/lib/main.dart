import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'features/shell/presentation/altiro_shell.dart';
import 'firebase_options.dart';
import 'theme/altiro_theme.dart';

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

class AltiroApp extends StatelessWidget {
  const AltiroApp({super.key, this.projectId, this.error});

  final String? projectId;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'altiro',
      debugShowCheckedModeBanner: false,
      theme: AltiroTheme.light(),
      home: error == null
          ? AltiroShell(projectId: projectId)
          : Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Error de Firebase: $error',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFF0442D),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
