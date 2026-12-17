import 'package:flutter/foundation.dart';

import 'user_profile.dart';

/// Contrato de perfil y consentimientos del comensal.
/// En la siguiente etapa se conectará a Firebase Auth + `users/{uid}` en Firestore.
abstract class ProfileRepository extends ChangeNotifier {
  UserProfile get profile;

  Future<void> updateProfile({
    required String name,
    required String email,
    required String phone,
  });

  Future<void> updateConsents({
    bool? locationConsent,
    bool? marketingConsent,
  });
}
