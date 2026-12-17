import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import '../../../core/config/firebase_emulators_config.dart';
import '../domain/order_models.dart';
import '../domain/orders_repository.dart';

/// Repositorio real de pedidos:
/// - Lectura reactiva desde Cloud Firestore (`orders` filtrados por `uid`).
/// - Mutaciones críticas (hold atómico, pago Webpay y cancelación) vía Cloud Functions.
class FirestoreOrdersRepository extends OrdersRepository {
  FirestoreOrdersRepository({
    required this.uid,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _functions =
           functions ?? FirebaseFunctions.instanceFor(region: kFunctionsRegion) {
    _listen();
  }

  final String uid;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;
  List<AltiroOrder> _orders = const [];

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('orders');

  @override
  List<AltiroOrder> get orders => List.unmodifiable(_orders);

  @override
  AltiroOrder? getById(String id) {
    for (final o in _orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  void _listen() {
    _subscription = _collection
        .where('uid', isEqualTo: uid)
        .snapshots(includeMetadataChanges: true)
        .listen(
          (snapshot) {
            final parsed = snapshot.docs
                .map((doc) => _fromMap(doc.id, doc.data()))
                .toList();
            parsed.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            _orders = parsed;
            notifyListeners();
          },
          onError: (Object error, StackTrace st) {
            debugPrint('Error escuchando orders en Firestore: $error');
          },
        );
  }

  String _formatDateIso(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  String _docIdFromOrderId(String orderId) =>
      orderId.startsWith('#') ? orderId.substring(1) : orderId;

  @override
  Future<AltiroOrder> createOrder(CreateOrderDraft draft) async {
    final callable = _functions.httpsCallable('createOrderHold');
    final response = await callable.call<Map<String, dynamic>>({
      'restaurantId': draft.restaurantId,
      'reservationDateIso': _formatDateIso(draft.reservationDate),
      'arrivalTime': draft.arrivalTime,
      'modality': draft.modality.name,
      'partySize': draft.partySize,
      'guestNames': draft.guestNames,
      'authorName': draft.authorName,
      if (draft.couponCode != null && draft.couponCode!.trim().isNotEmpty)
        'couponCode': draft.couponCode!.trim(),
      'items': draft.items
          .map(
            (i) => {
              'productId': i.productId,
              'personIndex': i.personIndex,
              'quantity': i.quantity,
              'note': i.note,
            },
          )
          .toList(),
    });

    final data = Map<String, dynamic>.from(response.data);
    final orderId = (data['orderId'] as String?) ?? '';
    final orderCode = (data['orderCode'] as String?) ?? '#$orderId';

    return AltiroOrder(
      id: orderCode,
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
      subtotalClp: (data['subtotalClp'] as num?)?.toInt() ?? draft.subtotalClp,
      discountClp: (data['discountClp'] as num?)?.toInt() ?? 0,
      totalClp: (data['totalClp'] as num?)?.toInt() ?? draft.totalClp,
      couponCode: draft.couponCode,
      status: OrderStatus.pendingPayment,
      paymentStatus: PaymentStatus.pending,
      authorName: draft.authorName,
    );
  }

  @override
  Future<WebpayInitInfo> initWebpayPayment({
    required String orderId,
    required String returnUrl,
  }) async {
    final callable = _functions.httpsCallable('initWebpayPayment');
    final res = await callable.call<Map<String, dynamic>>({
      'orderId': _docIdFromOrderId(orderId),
      'returnUrl': returnUrl,
    });
    final data = Map<String, dynamic>.from(res.data);
    return WebpayInitInfo(
      orderId: (data['orderId'] as String?) ?? _docIdFromOrderId(orderId),
      token: (data['token'] as String?) ?? '',
      checkoutUrl: (data['checkoutUrl'] as String?) ?? '',
      amountClp: (data['amountClp'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<void> confirmWebpayPayment({
    required String orderId,
    required String token,
  }) async {
    final callable = _functions.httpsCallable('confirmWebpayPayment');
    await callable.call<Map<String, dynamic>>({
      'orderId': _docIdFromOrderId(orderId),
      'token': token,
    });
  }

  @override
  Future<void> markOrderReviewed(String orderId) async {
    // La marca local se reflejará en el siguiente snapshot cuando el backend/reseña actualice.
    notifyListeners();
  }

  @override
  Future<CancellationResult> cancelOrder(
    String orderId, {
    String reason = '',
  }) async {
    final callable = _functions.httpsCallable('cancelOrderCustomer');
    final res = await callable.call<Map<String, dynamic>>({
      'orderId': _docIdFromOrderId(orderId),
      if (reason.trim().isNotEmpty) 'reason': reason.trim(),
    });
    final data = Map<String, dynamic>.from(res.data);
    return CancellationResult(
      outcome: (data['outcome'] as String?) ?? 'CANCELLED_FREE',
      message: (data['message'] as String?) ?? 'Solicitud procesada.',
    );
  }

  AltiroOrder _fromMap(String docId, Map<String, dynamic> data) {
    final rawCreated = data['createdAt'] ?? data['createdAtMs'];
    final DateTime createdAt;
    if (rawCreated is Timestamp) {
      createdAt = rawCreated.toDate();
    } else if (rawCreated is num) {
      createdAt = DateTime.fromMillisecondsSinceEpoch(rawCreated.toInt());
    } else {
      createdAt = DateTime.now();
    }

    final rawResDate = data['reservationDate'];
    DateTime reservationDate = createdAt;
    if (rawResDate is Timestamp) {
      reservationDate = rawResDate.toDate();
    } else if (data['reservationDateIso'] is String) {
      reservationDate =
          DateTime.tryParse(data['reservationDateIso'] as String) ?? createdAt;
    }

    final modalityName = (data['modality'] as String?) ?? 'dineIn';
    final modality = ReservationModality.values.firstWhere(
      (m) => m.name == modalityName,
      orElse: () => ReservationModality.dineIn,
    );

    final status = OrderStatus.fromBackend(
      (data['status'] as String?) ?? 'confirmed',
    );

    final payName = (data['paymentStatus'] as String?) ?? 'confirmed';
    final paymentStatus = PaymentStatus.values.firstWhere(
      (p) => p.name == payName,
      orElse: () => PaymentStatus.pending,
    );

    final rawItems = (data['items'] as List<dynamic>? ?? const []);
    final items = rawItems.whereType<Map<String, dynamic>>().map((i) {
      return CartItem(
        productId: (i['productId'] as String?) ?? '',
        name: (i['name'] as String?) ?? '',
        priceClp: (i['priceClp'] as num?)?.toInt() ?? 0,
        personIndex: (i['personIndex'] as num?)?.toInt() ?? 0,
        quantity: (i['quantity'] as num?)?.toInt() ?? 1,
        note: (i['note'] as String?) ?? '',
      );
    }).toList();

    final rawGuests = (data['guestNames'] as List<dynamic>? ?? const []);
    final guestNames = rawGuests.map((e) => e.toString()).toList();

    return AltiroOrder(
      id: (data['orderCode'] as String?) ?? '#$docId',
      restaurantId: (data['restaurantId'] as String?) ?? '',
      restaurantName: (data['restaurantName'] as String?) ?? 'Restaurante',
      restaurantEmoji: (data['restaurantEmoji'] as String?) ?? '🍽️',
      createdAt: createdAt,
      reservationDate: reservationDate,
      arrivalTime: (data['arrivalTime'] as String?) ?? '13:15',
      modality: modality,
      partySize: (data['partySize'] as num?)?.toInt() ?? 1,
      guestNames: guestNames.isEmpty ? const ['Persona 1'] : guestNames,
      items: items,
      subtotalClp: (data['subtotalClp'] as num?)?.toInt() ?? 0,
      discountClp: (data['discountClp'] as num?)?.toInt() ?? 0,
      totalClp: (data['totalClp'] as num?)?.toInt() ?? 0,
      couponCode: data['couponCode'] as String?,
      status: status,
      paymentStatus: paymentStatus,
      authorName: (data['authorName'] as String?) ?? 'Comensal altiro',
      reviewed: (data['reviewed'] as bool?) ?? false,
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
