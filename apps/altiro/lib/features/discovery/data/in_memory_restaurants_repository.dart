import '../domain/restaurant_model.dart';
import '../domain/restaurants_repository.dart';
import 'mock_restaurants_repository.dart';

/// Implementación temporal en memoria del catálogo de restaurantes.
class InMemoryRestaurantsRepository extends RestaurantsRepository {
  InMemoryRestaurantsRepository({
    List<RestaurantSummary>? seed,
  }) : _restaurants = List<RestaurantSummary>.from(
         seed ?? MockRestaurantsRepository.initialCatalog,
       );

  final List<RestaurantSummary> _restaurants;

  @override
  List<RestaurantSummary> get restaurants => List.unmodifiable(_restaurants);

  @override
  RestaurantSummary? getById(String id) {
    for (final r in _restaurants) {
      if (r.id == id) return r;
    }
    return null;
  }

  @override
  Future<void> addReview({
    required String restaurantId,
    required String orderId,
    required String author,
    required int stars,
    required String text,
  }) async {
    final index = _restaurants.indexWhere((r) => r.id == restaurantId);
    if (index < 0) return;

    final current = _restaurants[index];
    final review = RestaurantReviewSummary(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      author: author,
      stars: stars,
      text: text,
      orderId: orderId,
    );
    _restaurants[index] = current.copyWith(
      reviews: [review, ...current.reviews],
    );
    notifyListeners();
  }
}
