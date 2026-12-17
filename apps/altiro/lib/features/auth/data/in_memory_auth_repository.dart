import 'dart:async';

import '../domain/auth_repository.dart';

/// Implementación en memoria de AuthRepository exclusiva para widget tests.
class InMemoryAuthRepository implements AuthRepository {
  InMemoryAuthRepository({AuthUser? initialUser}) : _current = initialUser;

  AuthUser? _current;
  final _controller = StreamController<AuthUser?>.broadcast();

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => _current;

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final user = AuthUser(
      uid: 'test-uid',
      email: email.trim(),
      displayName: 'Comensal Test',
    );
    _current = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    final user = AuthUser(
      uid: 'test-uid',
      email: email.trim(),
      displayName: name.trim(),
    );
    _current = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {}

  @override
  Future<void> signOut() async {
    _current = null;
    _controller.add(null);
  }

  void dispose() {
    _controller.close();
  }
}
