enum ReservationModality {
  dineIn('Consumo presencial'),
  pickup('Retiro en local');

  const ReservationModality(this.label);
  final String label;
}

enum OrderStatus {
  pendingPayment('Pendiente de pago', -1),
  confirmed('Pedido confirmado', 0),
  preparing('En preparación', 1),
  ready('Listo para servir', 2),
  delivered('Entregado', 3),
  cancelled('Cancelado', -1),
  closedNoShow('Cerrado por inasistencia', -1),
  refundReview('En revisión de devolución', -1);

  const OrderStatus(this.label, this.stepIndex);
  final String label;
  final int stepIndex;

  bool get isTerminal =>
      this == OrderStatus.delivered ||
      this == OrderStatus.cancelled ||
      this == OrderStatus.closedNoShow;

  static const List<OrderStatus> progressSteps = [
    OrderStatus.confirmed,
    OrderStatus.preparing,
    OrderStatus.ready,
    OrderStatus.delivered,
  ];

  static OrderStatus fromBackend(String raw) {
    return switch (raw) {
      'pending_payment' || 'pendingPayment' => OrderStatus.pendingPayment,
      'confirmed' => OrderStatus.confirmed,
      'preparing' => OrderStatus.preparing,
      'ready' => OrderStatus.ready,
      'delivered' => OrderStatus.delivered,
      'cancelled' => OrderStatus.cancelled,
      'closed_no_show' || 'closedNoShow' => OrderStatus.closedNoShow,
      'refund_review' || 'refundReview' => OrderStatus.refundReview,
      _ => OrderStatus.confirmed,
    };
  }
}

enum PaymentStatus {
  confirmed('Pago confirmado'),
  pending('Pago pendiente'),
  uncertain('Pago en revisión'),
  rejected('Pago rechazado');

  const PaymentStatus(this.label);
  final String label;
}

class CartItem {
  const CartItem({
    required this.productId,
    required this.name,
    required this.priceClp,
    required this.personIndex,
    required this.quantity,
    this.note = '',
  });

  final String productId;
  final String name;
  final int priceClp;
  final int personIndex;
  final int quantity;
  final String note;

  int get lineTotalClp => priceClp * quantity;

  CartItem copyWith({
    int? quantity,
    String? note,
  }) {
    return CartItem(
      productId: productId,
      name: name,
      priceClp: priceClp,
      personIndex: personIndex,
      quantity: quantity ?? this.quantity,
      note: note ?? this.note,
    );
  }
}

class CreateOrderDraft {
  const CreateOrderDraft({
    required this.restaurantId,
    required this.restaurantName,
    required this.restaurantEmoji,
    required this.reservationDate,
    required this.arrivalTime,
    required this.modality,
    required this.partySize,
    required this.guestNames,
    required this.items,
    required this.authorName,
    this.couponCode,
    this.discountClp = 0,
  });

  final String restaurantId;
  final String restaurantName;
  final String restaurantEmoji;
  final DateTime reservationDate;
  final String arrivalTime;
  final ReservationModality modality;
  final int partySize;
  final List<String> guestNames;
  final List<CartItem> items;
  final String authorName;
  final String? couponCode;
  final int discountClp;

  int get subtotalClp => items.fold<int>(0, (sum, i) => sum + i.lineTotalClp);
  int get totalClp => (subtotalClp - discountClp).clamp(0, subtotalClp);
}

class AltiroOrder {
  const AltiroOrder({
    required this.id,
    required this.restaurantId,
    required this.restaurantName,
    required this.restaurantEmoji,
    required this.createdAt,
    required this.reservationDate,
    required this.arrivalTime,
    required this.modality,
    required this.partySize,
    required this.guestNames,
    required this.items,
    required this.subtotalClp,
    required this.discountClp,
    required this.totalClp,
    required this.status,
    required this.paymentStatus,
    required this.authorName,
    this.couponCode,
    this.reviewed = false,
  });

  final String id;
  final String restaurantId;
  final String restaurantName;
  final String restaurantEmoji;
  final DateTime createdAt;
  final DateTime reservationDate;
  final String arrivalTime;
  final ReservationModality modality;
  final int partySize;
  final List<String> guestNames;
  final List<CartItem> items;
  final int subtotalClp;
  final int discountClp;
  final int totalClp;
  final OrderStatus status;
  final PaymentStatus paymentStatus;
  final String authorName;
  final String? couponCode;
  final bool reviewed;

  bool get isActive =>
      !status.isTerminal &&
      (paymentStatus == PaymentStatus.confirmed ||
          paymentStatus == PaymentStatus.pending ||
          paymentStatus == PaymentStatus.uncertain);

  bool get canRequestCancellation =>
      status == OrderStatus.confirmed &&
      paymentStatus == PaymentStatus.confirmed;

  String get formattedReservationDate {
    final d = reservationDate.day.toString().padLeft(2, '0');
    final m = reservationDate.month.toString().padLeft(2, '0');
    final y = reservationDate.year.toString();
    return '$d/$m/$y';
  }

  String get formattedCreatedAt {
    final d = createdAt.day.toString().padLeft(2, '0');
    final m = createdAt.month.toString().padLeft(2, '0');
    final h = createdAt.hour.toString().padLeft(2, '0');
    final min = createdAt.minute.toString().padLeft(2, '0');
    return '$d/$m · $h:$min';
  }

  AltiroOrder copyWith({
    OrderStatus? status,
    PaymentStatus? paymentStatus,
    bool? reviewed,
  }) {
    return AltiroOrder(
      id: id,
      restaurantId: restaurantId,
      restaurantName: restaurantName,
      restaurantEmoji: restaurantEmoji,
      createdAt: createdAt,
      reservationDate: reservationDate,
      arrivalTime: arrivalTime,
      modality: modality,
      partySize: partySize,
      guestNames: guestNames,
      items: items,
      subtotalClp: subtotalClp,
      discountClp: discountClp,
      totalClp: totalClp,
      status: status ?? this.status,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      authorName: authorName,
      couponCode: couponCode,
      reviewed: reviewed ?? this.reviewed,
    );
  }
}
