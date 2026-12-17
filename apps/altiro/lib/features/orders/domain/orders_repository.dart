import 'package:flutter/foundation.dart';

import 'order_models.dart';

/// Contrato de persistencia y seguimiento de pedidos del comensal.
/// En la siguiente etapa se conectará a Cloud Firestore (`orders/{oid}`) y Cloud Functions.
abstract class OrdersRepository extends ChangeNotifier {
  List<AltiroOrder> get orders;

  List<AltiroOrder> get activeOrders =>
      orders.where((o) => o.isActive).toList(growable: false);

  List<AltiroOrder> get pastOrders =>
      orders.where((o) => !o.isActive).toList(growable: false);

  AltiroOrder? getById(String id);

  Future<AltiroOrder> createOrder(CreateOrderDraft draft);

  Future<void> markOrderReviewed(String orderId);

  Future<void> cancelOrder(String orderId);
}
