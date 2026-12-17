/// Usuario autenticado mínimo expuesto a la capa de presentación.
class AuthUser {
  const AuthUser({
    required this.uid,
    required this.email,
    this.displayName = '',
  });

  final String uid;
  final String email;
  final String displayName;
}

/// Excepción de dominio con mensaje amigable en español para la UI.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Contrato de autenticación desacoplado de Firebase Auth.
abstract class AuthRepository {
  Stream<AuthUser?> authStateChanges();

  AuthUser? get currentUser;

  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  Future<AuthUser> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  });

  Future<void> sendPasswordResetEmail({required String email});

  Future<void> signOut();
}
