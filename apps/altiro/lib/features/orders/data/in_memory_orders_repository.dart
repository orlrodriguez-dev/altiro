import '../domain/order_models.dart';
import '../domain/orders_repository.dart';

/// Implementación en memoria exclusiva para widget tests.
class InMemoryOrdersRepository extends OrdersRepository {
  InMemoryOrdersRepository({List<AltiroOrder>? seed})
    : _orders = List<AltiroOrder>.from(seed ?? const []);

  final List<AltiroOrder> _orders;
  int _sequence = 1029;

  @override
  List<AltiroOrder> get orders => List.unmodifiable(_orders);

  @override
  AltiroOrder? getById(String id) {
    for (final o in _orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  @override
  Future<AltiroOrder> createOrder(CreateOrderDraft draft) async {
    _sequence++;
    final order = AltiroOrder(
      id: '#ALT-$_sequence',
      restaurantId: draft.restaurantId,
      restaurantName: draft.restaurantName,
      restaurantEmoji: draft.restaurantEmoji,
      createdAt: DateTime.now(),
      reservationDate: draft.reservationDate,
      arrivalTime: draft.arrivalTime,
      modality: draft.modality,
      partySize: draft.partySize,
      guestNames: List<String>.unmodifiable(draft.guestNames),
      items: List<CartItem>.unmodifiable(draft.items),
      subtotalClp: draft.subtotalClp,
      discountClp: draft.discountClp,
      totalClp: draft.totalClp,
      couponCode: draft.couponCode,
      status: OrderStatus.confirmed,
      paymentStatus: PaymentStatus.confirmed,
      authorName: draft.authorName,
    );
    _orders.insert(0, order);
    notifyListeners();
    return order;
  }

  @override
  Future<WebpayInitInfo> initWebpayPayment({
    required String orderId,
    required String returnUrl,
  }) async {
    final order = getById(orderId);
    return WebpayInitInfo(
      orderId: orderId,
      token: 'test-token-$orderId',
      checkoutUrl: 'https://webpay3gint.transbank.cl/?token_ws=test-token',
      amountClp: order?.totalClp ?? 0,
    );
  }

  @override
  Future<void> confirmWebpayPayment({
    required String orderId,
    required String token,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) return;
    _orders[idx] = _orders[idx].copyWith(
      status: OrderStatus.confirmed,
      paymentStatus: PaymentStatus.confirmed,
    );
    notifyListeners();
  }

  @override
  Future<void> markOrderReviewed(String orderId) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) return;
    _orders[idx] = _orders[idx].copyWith(reviewed: true);
    notifyListeners();
  }

  @override
  Future<CancellationResult> cancelOrder(
    String orderId, {
    String reason = '',
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) {
      return const CancellationResult(
        outcome: 'NOT_FOUND',
        message: 'Pedido no encontrado.',
      );
    }
    final current = _orders[idx];
    if (!current.canRequestCancellation) {
      return const CancellationResult(
        outcome: 'CANCELLATION_REVIEW',
        message: 'Solicitud enviada a revisión.',
      );
    }
    _orders[idx] = current.copyWith(status: OrderStatus.cancelled);
    notifyListeners();
    return const CancellationResult(
      outcome: 'CANCELLED_FREE',
      message: 'Pedido cancelado gratuitamente.',
    );
  }
}
