import '../../features/discovery/data/firestore_restaurants_repository.dart';
import '../../features/discovery/data/in_memory_restaurants_repository.dart';
import '../../features/discovery/domain/restaurants_repository.dart';
import '../../features/orders/data/firestore_orders_repository.dart';
import '../../features/orders/data/in_memory_orders_repository.dart';
import '../../features/orders/domain/orders_repository.dart';
import '../../features/profile/data/firestore_profile_repository.dart';
import '../../features/profile/data/in_memory_profile_repository.dart';
import '../../features/profile/domain/profile_repository.dart';

/// Contenedor de repositorios de la app cliente.
/// En producción/staging usa Cloud Firestore; en widget tests usa memoria.
class AppRepositories {
  const AppRepositories({
    required this.restaurants,
    required this.orders,
    required this.profile,
  });

  factory AppRepositories.inMemory() {
    return AppRepositories(
      restaurants: InMemoryRestaurantsRepository(),
      orders: InMemoryOrdersRepository(),
      profile: InMemoryProfileRepository(),
    );
  }

  factory AppRepositories.firestore({
    required String uid,
    String initialName = '',
    String initialEmail = '',
  }) {
    return AppRepositories(
      restaurants: FirestoreRestaurantsRepository(),
      orders: FirestoreOrdersRepository(uid: uid),
      profile: FirestoreProfileRepository(
        uid: uid,
        initialName: initialName,
        initialEmail: initialEmail,
      ),
    );
  }

  final RestaurantsRepository restaurants;
  final OrdersRepository orders;
  final ProfileRepository profile;

  void dispose() {
    restaurants.dispose();
    orders.dispose();
    profile.dispose();
  }
}
