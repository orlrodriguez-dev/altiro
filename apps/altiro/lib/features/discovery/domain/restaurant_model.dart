class MenuItemSummary {
  const MenuItemSummary({
    required this.id,
    required this.name,
    required this.priceClp,
    required this.emoji,
    required this.category,
  });

  final String id;
  final String name;
  final int priceClp;
  final String emoji;
  final String category;
}

class RestaurantReviewSummary {
  const RestaurantReviewSummary({
    required this.id,
    required this.author,
    required this.stars,
    required this.text,
    this.reply = '',
    this.orderId,
  });

  final String id;
  final String author;
  final int stars;
  final String text;
  final String reply;
  final String? orderId;
}

class RestaurantSummary {
  const RestaurantSummary({
    required this.id,
    required this.name,
    required this.type,
    required this.emoji,
    required this.distanceMin,
    required this.blocksApprox,
    required this.available,
    required this.approved,
    required this.sponsored,
    required this.description,
    required this.mapX,
    required this.mapY,
    required this.products,
    required this.reviews,
    this.toleranceMin = 15,
  });

  final String id;
  final String name;
  final String type;
  final String emoji;
  final int distanceMin;
  final int blocksApprox;
  final bool available;
  final bool approved;
  final bool sponsored;
  final String description;
  final int toleranceMin;

  /// Posición relativa normalizada (0..1) para la vista previa de mapa.
  final double mapX;
  final double mapY;

  final List<MenuItemSummary> products;
  final List<RestaurantReviewSummary> reviews;

  double get averageRating {
    if (reviews.isEmpty) return 0;
    final total = reviews.fold<int>(0, (sum, r) => sum + r.stars);
    return total / reviews.length;
  }

  String get formattedRating =>
      averageRating.toStringAsFixed(1).replaceAll('.', ',');

  List<String> get categories {
    final seen = <String>{};
    final ordered = <String>[];
    for (final p in products) {
      if (seen.add(p.category)) {
        ordered.add(p.category);
      }
    }
    return ordered;
  }

  RestaurantSummary copyWith({
    List<RestaurantReviewSummary>? reviews,
    bool? available,
  }) {
    return RestaurantSummary(
      id: id,
      name: name,
      type: type,
      emoji: emoji,
      distanceMin: distanceMin,
      blocksApprox: blocksApprox,
      available: available ?? this.available,
      approved: approved,
      sponsored: sponsored,
      description: description,
      mapX: mapX,
      mapY: mapY,
      products: products,
      reviews: reviews ?? this.reviews,
      toleranceMin: toleranceMin,
    );
  }
}
