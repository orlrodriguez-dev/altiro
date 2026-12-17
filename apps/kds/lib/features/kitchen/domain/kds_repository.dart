import 'package:flutter/foundation.dart';

import 'kds_models.dart';

/// Contrato del repositorio operacional de altiro KDS.
abstract class KdsRepository extends ChangeNotifier {
  bool get isLoading;
  bool get isRefreshing;
  String? get errorMessage;
  KdsConnectionState get connectionState;
  DateTime? get lastSyncedAt;

  List<KdsRestaurantOption> get authorizedRestaurants;
  List<KdsRestaurantOption> get allRestaurantsForStagingLink;
  KdsRestaurantOption? get selectedRestaurant;
  List<KdsTicket> get activeTickets;

  Future<void> selectRestaurant(String restaurantId);

  /// Consulta explícita al servidor (botón Actualizar, Guía V2.0 secc. 12).
  Future<void> refreshFromServer();

  /// Transición lineal autorizada: confirmed -> preparing -> ready -> delivered.
  Future<void> advanceTicketStatus(KdsTicket ticket);

  /// Vincula rol `kitchen` en staging si la cuenta aún no tiene membresía asignada.
  Future<void> linkKitchenRoleInStaging(String restaurantId);
}
