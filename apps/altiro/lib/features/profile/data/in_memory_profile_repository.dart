import '../domain/profile_repository.dart';
import '../domain/user_profile.dart';

/// Implementación temporal en memoria del perfil de usuario.
class InMemoryProfileRepository extends ProfileRepository {
  InMemoryProfileRepository({UserProfile? initialProfile})
    : _profile = initialProfile ?? const UserProfile();

  UserProfile _profile;

  @override
  UserProfile get profile => _profile;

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
  }
}
