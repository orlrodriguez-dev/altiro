import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../core/utils/clp_formatter.dart';
import '../../../firebase_options.dart';
import '../domain/partners_auth_repository.dart';

/// Implementación real sobre Firebase Auth + Cloud Firestore (`altiro-staging`).
class FirebasePartnersAuthRepository implements PartnersAuthRepository {
  FirebasePartnersAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  PartnersAuthUser? _map(User? user) {
    if (user == null) return null;
    return PartnersAuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
    );
  }

  @override
  Stream<PartnersAuthUser?> authStateChanges() =>
      _auth.authStateChanges().map(_map);

  @override
  PartnersAuthUser? get currentUser => _map(_auth.currentUser);

  @override
  Future<PartnersAuthUser> signIn({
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
        throw const PartnersAuthFailure('No fue posible iniciar sesión.');
      }
      return mapped;
    } on FirebaseAuthException catch (e) {
      throw PartnersAuthFailure(_friendlyMessage(e.code));
    }
  }

  @override
  Future<PartnersAuthUser> registerAdminWithRestaurant({
    required String adminName,
    required String email,
    required String password,
    required NewRestaurantRegistration restaurant,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw const PartnersAuthFailure('No fue posible crear la cuenta.');
      }

      await user.updateDisplayName(adminName.trim());

      final rid = slugifyRestaurantId(restaurant.name);
      final roles = <String>[
        'admin',
        if (restaurant.includeKitchenRole) 'kitchen',
      ];

      final restRef = _firestore.collection('restaurants').doc(rid);
      final memberRef = restRef.collection('members').doc(user.uid);

      final batch = _firestore.batch();
      batch.set(restRef, {
        'name': restaurant.name.trim(),
        'type': restaurant.type.trim(),
        'emoji': restaurant.emoji,
        'description': restaurant.description.trim(),
        'ownerUid': user.uid,
        'distanceMin': 6,
        'blocksApprox': 4,
        'available': true,
        'approved': true,
        'sponsored': false,
        'premium': false,
        'toleranceMin': 15,
        'totalTables': 10,
        'altiroQuota': 4,
        'conventionalLoad': 0,
        'mapX': 0.5,
        'mapY': 0.5,
        'products': const <Map<String, dynamic>>[],
        'reviews': const <Map<String, dynamic>>[],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      batch.set(memberRef, {
        'uid': user.uid,
        'name': adminName.trim(),
        'email': email.trim(),
        'roles': roles,
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();

      await user.reload();
      return _map(_auth.currentUser) ??
          PartnersAuthUser(
            uid: user.uid,
            email: email.trim(),
            displayName: adminName.trim(),
          );
    } on FirebaseAuthException catch (e) {
      throw PartnersAuthFailure(_friendlyMessage(e.code));
    }
  }

  @override
  Future<String> createStaffAuthAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    final appName = 'partners_staff_${DateTime.now().millisecondsSinceEpoch}';
    final secondaryApp = await Firebase.initializeApp(
      name: appName,
      options: DefaultFirebaseOptions.currentPlatform,
    );
    try {
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
      final cred = await secondaryAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final staffUser = cred.user;
      if (staffUser == null) {
        throw const PartnersAuthFailure(
          'No fue posible crear la cuenta del personal de cocina.',
        );
      }
      await staffUser.updateDisplayName(name.trim());
      final uid = staffUser.uid;
      await secondaryAuth.signOut();
      return uid;
    } on FirebaseAuthException catch (e) {
      throw PartnersAuthFailure(_friendlyMessage(e.code));
    } finally {
      await secondaryApp.delete();
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  String _friendlyMessage(String code) {
    return switch (code) {
      'invalid-email' => 'El formato del correo electrónico no es válido.',
      'user-not-found' || 'wrong-password' || 'invalid-credential' =>
        'Correo o contraseña incorrectos.',
      'email-already-in-use' =>
        'Ya existe una cuenta registrada con ese correo electrónico.',
      'weak-password' =>
        'La contraseña es demasiado débil. Usa al menos 6 caracteres.',
      'too-many-requests' =>
        'Demasiados intentos seguidos. Espera un momento antes de reintentar.',
      'network-request-failed' => 'Sin conexión con el servidor.',
      _ => 'No pudimos completar la autenticación ($code).',
    };
  }
}
