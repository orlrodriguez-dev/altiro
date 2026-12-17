import 'package:firebase_auth/firebase_auth.dart';

import '../domain/kds_auth_repository.dart';

class FirebaseKdsAuthRepository implements KdsAuthRepository {
  FirebaseKdsAuthRepository({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  KdsAuthUser? _map(User? user) {
    if (user == null) return null;
    return KdsAuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
    );
  }

  @override
  Stream<KdsAuthUser?> authStateChanges() => _auth.authStateChanges().map(_map);

  @override
  KdsAuthUser? get currentUser => _map(_auth.currentUser);

  @override
  Future<KdsAuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final mapped = _map(cred.user);
      if (mapped == null) {
        throw const KdsAuthFailure('No fue posible iniciar sesión.');
      }
      return mapped;
    } on FirebaseAuthException catch (e) {
      throw KdsAuthFailure(_friendlyMessage(e.code));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  String _friendlyMessage(String code) {
    return switch (code) {
      'invalid-email' => 'El formato del correo electrónico no es válido.',
      'user-not-found' || 'wrong-password' || 'invalid-credential' =>
        'Correo o contraseña incorrectos.',
      'too-many-requests' =>
        'Demasiados intentos seguidos. Espera un momento antes de reintentar.',
      'network-request-failed' => 'Sin conexión con el servidor.',
      _ => 'No pudimos iniciar sesión ($code).',
    };
  }
}
