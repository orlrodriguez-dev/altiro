class KdsAuthUser {
  const KdsAuthUser({
    required this.uid,
    required this.email,
    this.displayName = '',
  });

  final String uid;
  final String email;
  final String displayName;
}

class KdsAuthFailure implements Exception {
  const KdsAuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract class KdsAuthRepository {
  Stream<KdsAuthUser?> authStateChanges();
  KdsAuthUser? get currentUser;

  Future<KdsAuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  Future<void> signOut();
}
