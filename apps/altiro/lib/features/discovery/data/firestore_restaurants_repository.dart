import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../domain/restaurant_model.dart';
import '../domain/restaurants_repository.dart';
import 'mock_restaurants_repository.dart';

/// Implementación real sobre Cloud Firestore (`restaurants/{rid}`).
/// Incluye carga inicial (seed) controlada SOLO si la colección está vacía.
class FirestoreRestaurantsRepository extends RestaurantsRepository {
  FirestoreRestaurantsRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance {
    _init();
  }

  final FirebaseFirestore _firestore;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;
  List<RestaurantSummary> _restaurants = const [];

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('restaurants');

  @override
  List<RestaurantSummary> get restaurants => List.unmodifiable(_restaurants);

  @override
  RestaurantSummary? getById(String id) {
    for (final r in _restaurants) {
      if (r.id == id) return r;
    }
    return null;
  }

  Future<void> _init() async {
    await _seedIfEmpty();
    _subscription = _collection.snapshots().listen(
      (snapshot) {
        _restaurants = snapshot.docs
            .map((doc) => _fromMap(doc.id, doc.data()))
            .toList(growable: false);
        notifyListeners();
      },
      onError: (Object error, StackTrace st) {
        debugPrint('Error escuchando restaurants en Firestore: $error');
      },
    );
  }

  /// Carga los locales base en `altiro-staging` únicamente si `restaurants` está vacía.
  Future<void> _seedIfEmpty() async {
    try {
      final existing = await _collection.limit(1).get();
      if (existing.docs.isNotEmpty) return;

      final batch = _firestore.batch();
      for (final r in MockRestaurantsRepository.initialCatalog) {
        batch.set(_collection.doc(r.id), _toMap(r));
      }
      await batch.commit();
      debugPrint('Seed inicial de restaurants creado en Cloud Firestore.');
    } catch (e) {
      debugPrint('No se pudo ejecutar el seed inicial de restaurants: $e');
    }
  }

  @override
  Future<void> addReview({
    required String restaurantId,
    required String orderId,
    required String author,
    required int stars,
    required String text,
  }) async {
    final reviewMap = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'author': author,
      'stars': stars,
      'text': text,
      'reply': '',
      'orderId': orderId,
    };
    await _collection.doc(restaurantId).update({
      'reviews': FieldValue.arrayUnion([reviewMap]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Map<String, dynamic> _toMap(RestaurantSummary r) {
    return {
      'name': r.name,
      'type': r.type,
      'emoji': r.emoji,
      'distanceMin': r.distanceMin,
      'blocksApprox': r.blocksApprox,
      'available': r.available,
      'approved': r.approved,
      'sponsored': r.sponsored,
      'description': r.description,
      'toleranceMin': r.toleranceMin,
      'mapX': r.mapX,
      'mapY': r.mapY,
      'products': r.products
          .map(
            (p) => {
              'id': p.id,
              'name': p.name,
              'priceClp': p.priceClp,
              'emoji': p.emoji,
              'category': p.category,
            },
          )
          .toList(),
      'reviews': r.reviews
          .map(
            (rev) => {
              'id': rev.id,
              'author': rev.author,
              'stars': rev.stars,
              'text': rev.text,
              'reply': rev.reply,
              if (rev.orderId != null) 'orderId': rev.orderId,
            },
          )
          .toList(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  RestaurantSummary _fromMap(String id, Map<String, dynamic> data) {
    final rawProducts = (data['products'] as List<dynamic>? ?? const []);
    final rawReviews = (data['reviews'] as List<dynamic>? ?? const []);

    return RestaurantSummary(
      id: id,
      name: (data['name'] as String?) ?? 'Restaurante',
      type: (data['type'] as String?) ?? '',
      emoji: (data['emoji'] as String?) ?? '🍽️',
      distanceMin: (data['distanceMin'] as num?)?.toInt() ?? 10,
      blocksApprox: (data['blocksApprox'] as num?)?.toInt() ?? 5,
      available: (data['available'] as bool?) ?? true,
      approved: (data['approved'] as bool?) ?? true,
      sponsored: (data['sponsored'] as bool?) ?? false,
      description: (data['description'] as String?) ?? '',
      toleranceMin: (data['toleranceMin'] as num?)?.toInt() ?? 15,
      mapX: (data['mapX'] as num?)?.toDouble() ?? 0.5,
      mapY: (data['mapY'] as num?)?.toDouble() ?? 0.5,
      products: rawProducts.whereType<Map<String, dynamic>>().map((p) {
        return MenuItemSummary(
          id: (p['id'] as String?) ?? '',
          name: (p['name'] as String?) ?? '',
          priceClp: (p['priceClp'] as num?)?.toInt() ?? 0,
          emoji: (p['emoji'] as String?) ?? '🍽️',
          category: (p['category'] as String?) ?? 'Carta',
        );
      }).toList(),
      reviews: rawReviews.whereType<Map<String, dynamic>>().map((rev) {
        return RestaurantReviewSummary(
          id: (rev['id'] as String?) ?? '',
          author: (rev['author'] as String?) ?? 'Comensal',
          stars: (rev['stars'] as num?)?.toInt() ?? 5,
          text: (rev['text'] as String?) ?? '',
          reply: (rev['reply'] as String?) ?? '',
          orderId: rev['orderId'] as String?,
        );
      }).toList(),
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
