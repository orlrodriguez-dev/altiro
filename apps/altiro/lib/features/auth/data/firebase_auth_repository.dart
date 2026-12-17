import 'package:firebase_auth/firebase_auth.dart';

import '../domain/auth_repository.dart';

/// Implementación real sobre Firebase Authentication (Email/Password).
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  AuthUser? _mapUser(User? user) {
    if (user == null) return null;
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
    );
  }

  @override
  Stream<AuthUser?> authStateChanges() =>
      _auth.authStateChanges().map(_mapUser);

  @override
  AuthUser? get currentUser => _mapUser(_auth.currentUser);

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final mapped = _mapUser(cred.user);
      if (mapped == null) {
        throw const AuthFailure('No fue posible iniciar sesión.');
      }
      return mapped;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_friendlyMessage(e.code));
    }
  }

  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw const AuthFailure('No fue posible crear la cuenta.');
      }
      await user.updateDisplayName(name.trim());
      await user.reload();
      return _mapUser(_auth.currentUser) ??
          AuthUser(
            uid: user.uid,
            email: email.trim(),
            displayName: name.trim(),
          );
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_friendlyMessage(e.code));
    }
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_friendlyMessage(e.code));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  String _friendlyMessage(String code) {
    return switch (code) {
      'invalid-email' => 'El formato del correo electrónico no es válido.',
      'user-not-found' || 'wrong-password' || 'invalid-credential' =>
        'Correo o contraseña incorrectos. Verifica tus datos e inténtalo de nuevo.',
      'email-already-in-use' =>
        'Ya existe una cuenta registrada con ese correo electrónico.',
      'weak-password' =>
        'La contraseña es demasiado débil. Usa al menos 6 caracteres.',
      'too-many-requests' =>
        'Demasiados intentos seguidos. Espera un momento antes de reintentar.',
      'user-disabled' => 'Esta cuenta ha sido deshabilitada.',
      'network-request-failed' =>
        'Sin conexión con el servidor. Verifica tu internet e inténtalo nuevamente.',
      _ => 'No pudimos completar la autenticación ($code). Inténtalo nuevamente.',
    };
  }
}
