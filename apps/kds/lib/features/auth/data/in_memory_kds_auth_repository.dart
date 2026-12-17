import 'dart:async';

import '../domain/kds_auth_repository.dart';

class InMemoryKdsAuthRepository implements KdsAuthRepository {
  InMemoryKdsAuthRepository({KdsAuthUser? initialUser})
    : _current = initialUser;

  KdsAuthUser? _current;
  final _controller = StreamController<KdsAuthUser?>.broadcast();

  @override
  Stream<KdsAuthUser?> authStateChanges() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  KdsAuthUser? get currentUser => _current;

  @override
  Future<KdsAuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final user = KdsAuthUser(
      uid: 'kitchen-uid',
      email: email.trim(),
      displayName: 'Cocina Test',
    );
    _current = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _controller.add(null);
  }

  void dispose() {
    _controller.close();
  }
}
