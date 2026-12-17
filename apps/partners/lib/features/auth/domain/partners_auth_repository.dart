class PartnersAuthUser {
  const PartnersAuthUser({
    required this.uid,
    required this.email,
    this.displayName = '',
  });

  final String uid;
  final String email;
  final String displayName;
}

class PartnersAuthFailure implements Exception {
  const PartnersAuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

class NewRestaurantRegistration {
  const NewRestaurantRegistration({
    required this.name,
    required this.type,
    required this.emoji,
    required this.description,
    required this.includeKitchenRole,
  });

  final String name;
  final String type;
  final String emoji;
  final String description;
  final bool includeKitchenRole;
}

abstract class PartnersAuthRepository {
  Stream<PartnersAuthUser?> authStateChanges();
  PartnersAuthUser? get currentUser;

  Future<PartnersAuthUser> signIn({
    required String email,
    required String password,
  });

  /// Crea la cuenta del administrador, registra su restaurante en Firestore y
  /// crea su membresía `members/{uid}` con rol `admin` (y opcionalmente `kitchen`).
  Future<PartnersAuthUser> registerAdminWithRestaurant({
    required String adminName,
    required String email,
    required String password,
    required NewRestaurantRegistration restaurant,
  });

  /// Crea una cuenta individual de Firebase Auth para personal de cocina
  /// SIN cerrar la sesión activa del administrador. Devuelve el `uid` creado.
  Future<String> createStaffAuthAccount({
    required String name,
    required String email,
    required String password,
  });

  Future<void> signOut();
}
