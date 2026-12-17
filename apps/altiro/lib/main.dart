import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/firebase_emulators_config.dart';
import 'core/di/app_repositories.dart';
import 'features/auth/data/firebase_auth_repository.dart';
import 'features/auth/domain/auth_repository.dart';
import 'features/auth/presentation/auth_screen.dart';
import 'features/shell/presentation/altiro_shell.dart';
import 'firebase_options.dart';
import 'theme/altiro_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    await configureFirebaseEmulatorsIfEnabled();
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
    this.authRepository,
    this.repositoriesBuilder,
  });

  final String? projectId;
  final String? error;
  final AuthRepository? authRepository;
  final AppRepositories Function(AuthUser user)? repositoriesBuilder;

  @override
  State<AltiroApp> createState() => _AltiroAppState();
}

class _AltiroAppState extends State<AltiroApp> {
  AuthRepository? _authRepository;
  StreamSubscription<AuthUser?>? _authSub;
  AuthUser? _currentUser;
  bool _authReady = false;
  AppRepositories? _sessionRepositories;

  @override
  void initState() {
    super.initState();
    if (widget.error != null) return;

    _authRepository = widget.authRepository ?? FirebaseAuthRepository();
    _syncSession(_authRepository!.currentUser, initial: true);
    _authSub = _authRepository!.authStateChanges().listen((user) {
      if (!mounted) return;
      _syncSession(user);
    });
  }

  void _syncSession(AuthUser? user, {bool initial = false}) {
    final prevUid = _currentUser?.uid;
    final nextUid = user?.uid;

    if (prevUid != nextUid || (user != null && _sessionRepositories == null)) {
      _sessionRepositories?.dispose();
      _sessionRepositories = user == null
          ? null
          : (widget.repositoriesBuilder != null
              ? widget.repositoriesBuilder!(user)
              : AppRepositories.firestore(
                  uid: user.uid,
                  initialName: user.displayName,
                  initialEmail: user.email,
                ));
    }

    if (initial) {
      _currentUser = user;
      _authReady = user != null;
    } else {
      setState(() {
        _currentUser = user;
        _authReady = true;
      });
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _sessionRepositories?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'altiro',
      debugShowCheckedModeBanner: false,
      theme: AltiroTheme.light(),
      home: _buildHome(),
    );
  }

  Widget _buildHome() {
    if (widget.error != null) {
      return Scaffold(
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
      );
    }

    if (!_authReady) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final user = _currentUser;
    final repos = _sessionRepositories;
    if (user == null || repos == null) {
      return AuthScreen(
        authRepository: _authRepository!,
        projectId: widget.projectId,
      );
    }

    return AltiroShell(
      key: ValueKey('shell-${user.uid}'),
      repositories: repos,
      projectId: widget.projectId,
      onSignOut: () => _authRepository!.signOut(),
    );
  }
}
