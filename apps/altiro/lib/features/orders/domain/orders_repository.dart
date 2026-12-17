import 'package:flutter/foundation.dart';

import 'order_models.dart';

class WebpayInitInfo {
  const WebpayInitInfo({
    required this.orderId,
    required this.token,
    required this.checkoutUrl,
    required this.amountClp,
  });

  final String orderId;
  final String token;
  final String checkoutUrl;
  final int amountClp;
}

class CancellationResult {
  const CancellationResult({
    required this.outcome,
    required this.message,
  });

  final String outcome;
  final String message;
}

/// Contrato de persistencia y seguimiento de pedidos del comensal.
/// Las mutaciones críticas se ejecutan en el backend mediante Cloud Functions.
abstract class OrdersRepository extends ChangeNotifier {
  List<AltiroOrder> get orders;

  List<AltiroOrder> get activeOrders =>
      orders.where((o) => o.isActive).toList(growable: false);

  List<AltiroOrder> get pastOrders =>
      orders.where((o) => !o.isActive).toList(growable: false);

  AltiroOrder? getById(String id);

  /// Crea hold atómico en servidor (`createOrderHold`).
  Future<AltiroOrder> createOrder(CreateOrderDraft draft);

  /// Inicia transacción Webpay Plus en backend (`initWebpayPayment`).
  Future<WebpayInitInfo> initWebpayPayment({
    required String orderId,
    required String returnUrl,
  });

  /// Confirma retorno Webpay en backend (`confirmWebpayPayment`).
  Future<void> confirmWebpayPayment({
    required String orderId,
    required String token,
  });

  Future<void> markOrderReviewed(String orderId);

  /// Solicita cancelación en servidor (`cancelOrderCustomer`: gratuita >=15m o revisión).
  Future<CancellationResult> cancelOrder(String orderId, {String reason = ''});
}
