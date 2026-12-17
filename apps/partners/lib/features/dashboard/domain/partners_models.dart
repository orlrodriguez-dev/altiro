class PartnerMenuItem {
  const PartnerMenuItem({
    required this.id,
    required this.name,
    required this.category,
    required this.priceClp,
    required this.emoji,
    this.stock = 20,
    this.available = true,
  });

  final String id;
  final String name;
  final String category;
  final int priceClp;
  final String emoji;
  final int stock;
  final bool available;

  PartnerMenuItem copyWith({
    String? name,
    String? category,
    int? priceClp,
    int? stock,
    bool? available,
  }) {
    return PartnerMenuItem(
      id: id,
      name: name ?? this.name,
      category: category ?? this.category,
      priceClp: priceClp ?? this.priceClp,
      emoji: emoji,
      stock: stock ?? this.stock,
      available: available ?? this.available,
    );
  }
}

class PartnerReview {
  const PartnerReview({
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

  PartnerReview copyWith({String? reply}) {
    return PartnerReview(
      id: id,
      author: author,
      stars: stars,
      text: text,
      reply: reply ?? this.reply,
      orderId: orderId,
    );
  }
}

class PartnerMember {
  const PartnerMember({
    required this.uid,
    required this.name,
    required this.email,
    required this.roles,
    required this.active,
  });

  final String uid;
  final String name;
  final String email;
  final List<String> roles;
  final bool active;

  bool get isAdmin => roles.contains('admin');
  bool get isKitchen => roles.contains('kitchen');

  PartnerMember copyWith({List<String>? roles, bool? active}) {
    return PartnerMember(
      uid: uid,
      name: name,
      email: email,
      roles: roles ?? this.roles,
      active: active ?? this.active,
    );
  }
}

class PartnerOrder {
  const PartnerOrder({
    required this.docId,
    required this.orderCode,
    required this.restaurantId,
    required this.arrivalTime,
    required this.isPickup,
    required this.partySize,
    required this.itemsSummary,
    required this.totalClp,
    required this.status,
    required this.paymentStatus,
    required this.arrived,
    required this.createdAt,
  });

  final String docId;
  final String orderCode;
  final String restaurantId;
  final String arrivalTime;
  final bool isPickup;
  final int partySize;
  final String itemsSummary;
  final int totalClp;
  final String status;
  final String paymentStatus;
  final bool arrived;
  final DateTime createdAt;

  bool get isDelivered => status == 'delivered';
  bool get isCancelled => status == 'cancelled';
  bool get isActive => !isDelivered && !isCancelled;

  String get statusLabel {
    return switch (status) {
      'confirmed' => 'Confirmado',
      'preparing' => 'En preparación',
      'ready' => 'Listo para servir',
      'delivered' => 'Entregado',
      'cancelled' => 'Cancelado',
      _ => status,
    };
  }

  PartnerOrder copyWith({String? status, bool? arrived}) {
    return PartnerOrder(
      docId: docId,
      orderCode: orderCode,
      restaurantId: restaurantId,
      arrivalTime: arrivalTime,
      isPickup: isPickup,
      partySize: partySize,
      itemsSummary: itemsSummary,
      totalClp: totalClp,
      status: status ?? this.status,
      paymentStatus: paymentStatus,
      arrived: arrived ?? this.arrived,
      createdAt: createdAt,
    );
  }
}

class PartnerRestaurant {
  const PartnerRestaurant({
    required this.id,
    required this.name,
    required this.type,
    required this.emoji,
    required this.description,
    required this.available,
    required this.approved,
    required this.premium,
    required this.totalTables,
    required this.altiroQuota,
    required this.conventionalLoad,
    required this.toleranceMin,
    required this.products,
    required this.reviews,
  });

  final String id;
  final String name;
  final String type;
  final String emoji;
  final String description;
  final bool available;
  final bool approved;
  final bool premium;
  final int totalTables;
  final int altiroQuota;
  final int conventionalLoad;
  final int toleranceMin;
  final List<PartnerMenuItem> products;
  final List<PartnerReview> reviews;

  PartnerRestaurant copyWith({
    bool? available,
    bool? premium,
    int? totalTables,
    int? altiroQuota,
    int? conventionalLoad,
    int? toleranceMin,
    List<PartnerMenuItem>? products,
    List<PartnerReview>? reviews,
  }) {
    return PartnerRestaurant(
      id: id,
      name: name,
      type: type,
      emoji: emoji,
      description: description,
      available: available ?? this.available,
      approved: approved,
      premium: premium ?? this.premium,
      totalTables: totalTables ?? this.totalTables,
      altiroQuota: altiroQuota ?? this.altiroQuota,
      conventionalLoad: conventionalLoad ?? this.conventionalLoad,
      toleranceMin: toleranceMin ?? this.toleranceMin,
      products: products ?? this.products,
      reviews: reviews ?? this.reviews,
    );
  }
}
