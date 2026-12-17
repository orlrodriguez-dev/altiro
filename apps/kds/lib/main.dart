import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/firebase_emulators_config.dart';
import 'features/auth/data/firebase_kds_auth_repository.dart';
import 'features/auth/domain/kds_auth_repository.dart';
import 'features/auth/presentation/kds_auth_screen.dart';
import 'features/kitchen/data/firestore_kds_repository.dart';
import 'features/kitchen/domain/kds_repository.dart';
import 'features/kitchen/presentation/kds_board_screen.dart';
import 'firebase_options.dart';
import 'theme/kds_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    await configureFirebaseEmulatorsIfEnabled();
    runApp(AltiroKdsApp(projectId: Firebase.app().options.projectId));
  } catch (e, st) {
    debugPrint('Error al inicializar Firebase en altiro KDS: $e\n$st');
    runApp(AltiroKdsApp(error: e.toString()));
  }
}

class AltiroKdsApp extends StatefulWidget {
  const AltiroKdsApp({
    super.key,
    this.projectId,
    this.error,
    this.authRepository,
    this.kdsRepositoryBuilder,
  });

  final String? projectId;
  final String? error;
  final KdsAuthRepository? authRepository;
  final KdsRepository Function(KdsAuthUser user)? kdsRepositoryBuilder;

  @override
  State<AltiroKdsApp> createState() => _AltiroKdsAppState();
}

class _AltiroKdsAppState extends State<AltiroKdsApp> {
  KdsAuthRepository? _authRepository;
  StreamSubscription<KdsAuthUser?>? _authSub;
  KdsAuthUser? _currentUser;
  bool _authReady = false;
  KdsRepository? _kdsRepository;

  @override
  void initState() {
    super.initState();
    if (widget.error != null) return;

    _authRepository = widget.authRepository ?? FirebaseKdsAuthRepository();
    _syncSession(_authRepository!.currentUser, initial: true);
    _authSub = _authRepository!.authStateChanges().listen((user) {
      if (!mounted) return;
      _syncSession(user);
    });
  }

  void _syncSession(KdsAuthUser? user, {bool initial = false}) {
    final prevUid = _currentUser?.uid;
    final nextUid = user?.uid;

    if (prevUid != nextUid || (user != null && _kdsRepository == null)) {
      _kdsRepository?.dispose();
      _kdsRepository = user == null
          ? null
          : (widget.kdsRepositoryBuilder != null
              ? widget.kdsRepositoryBuilder!(user)
              : FirestoreKdsRepository(uid: user.uid));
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
    _kdsRepository?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'altiro KDS',
      debugShowCheckedModeBanner: false,
      theme: KdsTheme.light(),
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
                color: KdsColors.accentCoral,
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
    final repo = _kdsRepository;
    if (user == null || repo == null) {
      return KdsAuthScreen(
        authRepository: _authRepository!,
        projectId: widget.projectId,
      );
    }

    return KdsBoardScreen(
      key: ValueKey('kds-${user.uid}'),
      repository: repo,
      userEmail: user.email,
      onSignOut: () => _authRepository!.signOut(),
    );
  }
}
