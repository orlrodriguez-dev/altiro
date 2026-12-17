import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/firebase_emulators_config.dart';
import 'features/auth/data/firebase_partners_auth_repository.dart';
import 'features/auth/domain/partners_auth_repository.dart';
import 'features/auth/presentation/partners_auth_screen.dart';
import 'features/dashboard/data/firestore_partners_repository.dart';
import 'features/dashboard/domain/partners_repository.dart';
import 'features/dashboard/presentation/partners_shell_screen.dart';
import 'firebase_options.dart';
import 'theme/partners_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    await configureFirebaseEmulatorsIfEnabled();
    runApp(AltiroPartnersApp(projectId: Firebase.app().options.projectId));
  } catch (e, st) {
    debugPrint('Error al inicializar Firebase en altiro Partners: $e\n$st');
    runApp(AltiroPartnersApp(error: e.toString()));
  }
}

class AltiroPartnersApp extends StatefulWidget {
  const AltiroPartnersApp({
    super.key,
    this.projectId,
    this.error,
    this.authRepository,
    this.partnersRepositoryBuilder,
  });

  final String? projectId;
  final String? error;
  final PartnersAuthRepository? authRepository;
  final PartnersRepository Function(PartnersAuthUser user)?
      partnersRepositoryBuilder;

  @override
  State<AltiroPartnersApp> createState() => _AltiroPartnersAppState();
}

class _AltiroPartnersAppState extends State<AltiroPartnersApp> {
  PartnersAuthRepository? _authRepository;
  StreamSubscription<PartnersAuthUser?>? _authSub;
  PartnersAuthUser? _currentUser;
  bool _authReady = false;
  PartnersRepository? _partnersRepository;

  @override
  void initState() {
    super.initState();
    if (widget.error != null) return;

    _authRepository = widget.authRepository ?? FirebasePartnersAuthRepository();
    _syncSession(_authRepository!.currentUser, initial: true);
    _authSub = _authRepository!.authStateChanges().listen((user) {
      if (!mounted) return;
      _syncSession(user);
    });
  }

  void _syncSession(PartnersAuthUser? user, {bool initial = false}) {
    final prevUid = _currentUser?.uid;
    final nextUid = user?.uid;

    if (prevUid != nextUid || (user != null && _partnersRepository == null)) {
      _partnersRepository?.dispose();
      _partnersRepository = user == null
          ? null
          : (widget.partnersRepositoryBuilder != null
              ? widget.partnersRepositoryBuilder!(user)
              : FirestorePartnersRepository(uid: user.uid));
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
    _partnersRepository?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'altiro Partners',
      debugShowCheckedModeBanner: false,
      theme: PartnersTheme.light(),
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
                color: PartnersColors.accentCoral,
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
    final repo = _partnersRepository;
    if (user == null || repo == null) {
      return PartnersAuthScreen(
        authRepository: _authRepository!,
        projectId: widget.projectId,
      );
    }

    return PartnersShellScreen(
      key: ValueKey('partners-${user.uid}'),
      currentUser: user,
      authRepository: _authRepository!,
      repository: repo,
    );
  }
}
