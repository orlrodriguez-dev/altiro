import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

const bool kUseFirebaseEmulators = bool.fromEnvironment(
  'USE_EMULATORS',
  defaultValue: false,
);

const String kFunctionsRegion = 'southamerica-west1';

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

  debugPrint(
    'Firebase Emulators (Partners) activos en $host (Auth:9099, FS:8080, Fn:5001)',
  );
}
