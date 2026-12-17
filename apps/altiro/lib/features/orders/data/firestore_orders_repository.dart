import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../domain/order_models.dart';
import '../domain/orders_repository.dart';

/// Implementación real sobre Cloud Firestore (`orders/{oid}`) filtrada por `uid`.
class FirestoreOrdersRepository extends OrdersRepository {
  FirestoreOrdersRepository({
    required this.uid,
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance {
    _listen();
  }

  final String uid;
  final FirebaseFirestore _firestore;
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

  @override
  Future<AltiroOrder> createOrder(CreateOrderDraft draft) async {
    final now = DateTime.now();
    final suffix = (now.millisecondsSinceEpoch % 9000 + 1000).toString();
    final docId = 'ALT-$suffix';

    final order = AltiroOrder(
      id: '#$docId',
      restaurantId: draft.restaurantId,
      restaurantName: draft.restaurantName,
      restaurantEmoji: draft.restaurantEmoji,
      createdAt: now,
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

    await _collection.doc(docId).set({
      'uid': uid,
      'orderCode': order.id,
      'restaurantId': order.restaurantId,
      'restaurantName': order.restaurantName,
      'restaurantEmoji': order.restaurantEmoji,
      'reservationDate': Timestamp.fromDate(order.reservationDate),
      'arrivalTime': order.arrivalTime,
      'modality': order.modality.name,
      'partySize': order.partySize,
      'guestNames': order.guestNames,
      'items': order.items
          .map(
            (i) => {
              'productId': i.productId,
              'name': i.name,
              'priceClp': i.priceClp,
              'personIndex': i.personIndex,
              'quantity': i.quantity,
              'note': i.note,
            },
          )
          .toList(),
      'subtotalClp': order.subtotalClp,
      'discountClp': order.discountClp,
      'totalClp': order.totalClp,
      if (order.couponCode != null) 'couponCode': order.couponCode,
      'status': order.status.name,
      'paymentStatus': order.paymentStatus.name,
      'authorName': order.authorName,
      'reviewed': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return order;
  }

  String _docIdFromOrderId(String orderId) =>
      orderId.startsWith('#') ? orderId.substring(1) : orderId;

  @override
  Future<void> markOrderReviewed(String orderId) async {
    await _collection.doc(_docIdFromOrderId(orderId)).update({
      'reviewed': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> cancelOrder(String orderId) async {
    final current = getById(orderId);
    if (current == null || !current.canRequestCancellation) return;
    await _collection.doc(_docIdFromOrderId(orderId)).update({
      'status': OrderStatus.cancelled.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  AltiroOrder _fromMap(String docId, Map<String, dynamic> data) {
    final createdTs = data['createdAt'];
    final createdAt = createdTs is Timestamp ? createdTs.toDate() : DateTime.now();

    final resTs = data['reservationDate'];
    final reservationDate = resTs is Timestamp ? resTs.toDate() : createdAt;

    final modalityName = (data['modality'] as String?) ?? 'dineIn';
    final modality = ReservationModality.values.firstWhere(
      (m) => m.name == modalityName,
      orElse: () => ReservationModality.dineIn,
    );

    final statusName = (data['status'] as String?) ?? 'confirmed';
    final status = OrderStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => OrderStatus.confirmed,
    );

    final payName = (data['paymentStatus'] as String?) ?? 'confirmed';
    final paymentStatus = PaymentStatus.values.firstWhere(
      (p) => p.name == payName,
      orElse: () => PaymentStatus.confirmed,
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
