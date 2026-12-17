import 'package:flutter/foundation.dart';

import 'restaurant_model.dart';

/// Contrato de lectura de restaurantes y publicación de reseñas.
/// En la siguiente etapa se implementará sobre Cloud Firestore (`restaurants/{rid}`).
abstract class RestaurantsRepository extends ChangeNotifier {
  List<RestaurantSummary> get restaurants;

  RestaurantSummary? getById(String id);

  Future<void> addReview({
    required String restaurantId,
    required String orderId,
    required String author,
    required int stars,
    required String text,
  });
}
