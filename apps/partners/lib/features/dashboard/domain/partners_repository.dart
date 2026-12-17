import 'package:flutter/foundation.dart';

import 'partners_models.dart';

/// Contrato de administración del restaurante (altiro Partners).
abstract class PartnersRepository extends ChangeNotifier {
  bool get isLoading;
  String? get errorMessage;

  List<PartnerRestaurant> get authorizedRestaurants;
  PartnerRestaurant? get selectedRestaurant;
  List<PartnerOrder> get orders;
  List<PartnerMember> get members;

  Future<void> selectRestaurant(String restaurantId);
  Future<void> toggleReceiving(bool available);

  Future<void> addProduct({
    required String name,
    required String category,
    required int priceClp,
    required int stock,
    String emoji = '🍽️',
  });

  Future<void> updateProduct(PartnerMenuItem item);
  Future<void> deleteProduct(String productId);

  Future<void> updateCapacity({
    required int totalTables,
    required int altiroQuota,
    required int conventionalLoad,
    required int toleranceMin,
  });

  Future<void> confirmArrival(String orderDocId);
  Future<void> sendLateNotice(String orderDocId);
  Future<void> closeNoShow(String orderDocId, {required String reason});
  Future<void> markOrderDelivered(String orderDocId);

  Future<String> requestPremiumCheckout();
  Future<void> cancelPremiumRenewal();

  Future<void> replyToReview({
    required String reviewId,
    required String reply,
  });

  Future<void> addTeamMember({
    required String uid,
    required String name,
    required String email,
    required List<String> roles,
  });

  Future<void> toggleMemberActive(String memberUid, bool active);
  Future<void> toggleMemberKitchenRole(String memberUid, bool hasKitchen);
}
