import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'core/di/app_repositories.dart';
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

class AltiroApp extends StatefulWidget {
  const AltiroApp({
    super.key,
    this.projectId,
    this.error,
    this.repositories,
  });

  final String? projectId;
  final String? error;
  final AppRepositories? repositories;

  @override
  State<AltiroApp> createState() => _AltiroAppState();
}

class _AltiroAppState extends State<AltiroApp> {
  late final AppRepositories _repositories;
  late final bool _ownsRepositories;

  @override
  void initState() {
    super.initState();
    _ownsRepositories = widget.repositories == null;
    _repositories = widget.repositories ?? AppRepositories.inMemory();
  }

  @override
  void dispose() {
    if (_ownsRepositories) {
      _repositories.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'altiro',
      debugShowCheckedModeBanner: false,
      theme: AltiroTheme.light(),
      home: widget.error == null
          ? AltiroShell(
              repositories: _repositories,
              projectId: widget.projectId,
            )
          : Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Error de Firebase: ${widget.error}',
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
