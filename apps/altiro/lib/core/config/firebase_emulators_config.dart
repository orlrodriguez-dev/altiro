import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Flag de compilación: `--dart-define=USE_EMULATORS=true`
const bool kUseFirebaseEmulators = bool.fromEnvironment(
  'USE_EMULATORS',
  defaultValue: false,
);

const String kFunctionsRegion = 'southamerica-west1';

/// Conecta Auth, Firestore y Cloud Functions a Firebase Emulator Suite cuando
/// se compila con `--dart-define=USE_EMULATORS=true`.
Future<void> configureFirebaseEmulatorsIfEnabled() async {
  if (!kUseFirebaseEmulators) return;

  final host = (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
      ? '10.0.2.2'
      : 'localhost';

  await FirebaseAuth.instance.useAuthEmulator(host, 9099);
  FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
  FirebaseFunctions.instanceFor(
    region: kFunctionsRegion,
  ).useFunctionsEmulator(host, 5001);

  debugPrint('Firebase Emulators activos en $host (Auth:9099, FS:8080, Fn:5001)');
}
