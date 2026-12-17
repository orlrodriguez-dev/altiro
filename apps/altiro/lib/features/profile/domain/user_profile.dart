class UserProfile {
  const UserProfile({
    this.name = '',
    this.email = '',
    this.phone = '',
    this.locationConsent = false,
    this.marketingConsent = false,
  });

  final String name;
  final String email;
  final String phone;
  final bool locationConsent;
  final bool marketingConsent;

  String get displayName =>
      name.trim().isNotEmpty ? name.trim() : 'Comensal altiro';

  String get initial => displayName.substring(0, 1).toUpperCase();

  UserProfile copyWith({
    String? name,
    String? email,
    String? phone,
    bool? locationConsent,
    bool? marketingConsent,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      locationConsent: locationConsent ?? this.locationConsent,
      marketingConsent: marketingConsent ?? this.marketingConsent,
    );
  }
}
