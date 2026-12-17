import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../domain/profile_repository.dart';
import '../domain/user_profile.dart';

/// Implementación real sobre Cloud Firestore (`users/{uid}`).
class FirestoreProfileRepository extends ProfileRepository {
  FirestoreProfileRepository({
    required this.uid,
    String initialName = '',
    String initialEmail = '',
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _profile = UserProfile(name: initialName, email: initialEmail) {
    _init(initialName: initialName, initialEmail: initialEmail);
  }

  final String uid;
  final FirebaseFirestore _firestore;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _subscription;
  UserProfile _profile;

  DocumentReference<Map<String, dynamic>> get _doc =>
      _firestore.collection('users').doc(uid);

  @override
  UserProfile get profile => _profile;

  Future<void> _init({
    required String initialName,
    required String initialEmail,
  }) async {
    try {
      final snap = await _doc.get();
      if (!snap.exists) {
        await _doc.set({
          'name': initialName.trim(),
          'email': initialEmail.trim(),
          'phone': '',
          'locationConsent': false,
          'marketingConsent': false,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('Error inicializando documento users/$uid: $e');
    }

    _subscription = _doc.snapshots().listen(
      (snap) {
        final data = snap.data();
        if (data == null) return;
        _profile = UserProfile(
          name: (data['name'] as String?) ?? _profile.name,
          email: (data['email'] as String?) ?? _profile.email,
          phone: (data['phone'] as String?) ?? '',
          locationConsent: (data['locationConsent'] as bool?) ?? false,
          marketingConsent: (data['marketingConsent'] as bool?) ?? false,
        );
        notifyListeners();
      },
      onError: (Object error, StackTrace st) {
        debugPrint('Error escuchando users/$uid en Firestore: $error');
      },
    );
  }

  @override
  Future<void> updateProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    _profile = _profile.copyWith(
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
    );
    notifyListeners();
    await _doc.set({
      'name': _profile.name,
      'email': _profile.email,
      'phone': _profile.phone,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> updateConsents({
    bool? locationConsent,
    bool? marketingConsent,
  }) async {
    _profile = _profile.copyWith(
      locationConsent: locationConsent ?? _profile.locationConsent,
      marketingConsent: marketingConsent ?? _profile.marketingConsent,
    );
    notifyListeners();
    await _doc.set({
      'locationConsent': _profile.locationConsent,
      'marketingConsent': _profile.marketingConsent,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
