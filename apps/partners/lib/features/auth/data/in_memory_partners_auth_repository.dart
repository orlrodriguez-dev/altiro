import 'dart:async';

import '../domain/partners_auth_repository.dart';

class InMemoryPartnersAuthRepository implements PartnersAuthRepository {
  InMemoryPartnersAuthRepository({PartnersAuthUser? initialUser})
    : _current = initialUser;

  PartnersAuthUser? _current;
  final _controller = StreamController<PartnersAuthUser?>.broadcast();
  int _staffSeq = 1;

  @override
  Stream<PartnersAuthUser?> authStateChanges() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  PartnersAuthUser? get currentUser => _current;

  @override
  Future<PartnersAuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final user = PartnersAuthUser(
      uid: 'admin-uid',
      email: email.trim(),
      displayName: 'Admin Local',
    );
    _current = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<PartnersAuthUser> registerAdminWithRestaurant({
    required String adminName,
    required String email,
    required String password,
    required NewRestaurantRegistration restaurant,
  }) async {
    final user = PartnersAuthUser(
      uid: 'admin-uid',
      email: email.trim(),
      displayName: adminName.trim(),
    );
    _current = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<String> createStaffAuthAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    _staffSeq++;
    return 'kitchen-staff-$_staffSeq';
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
