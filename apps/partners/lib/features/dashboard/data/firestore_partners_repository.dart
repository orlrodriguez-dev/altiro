import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import '../../../core/config/firebase_emulators_config.dart';
import '../domain/partners_models.dart';
import '../domain/partners_repository.dart';

/// Implementación real de altiro Partners sobre Cloud Firestore y Cloud Functions.
class FirestorePartnersRepository extends PartnersRepository {
  FirestorePartnersRepository({
    required this.uid,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _functions =
           functions ?? FirebaseFunctions.instanceFor(region: kFunctionsRegion) {
    _bootstrap();
  }

  final String uid;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _restSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ordersSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _membersSub;

  bool _isLoading = true;
  String? _errorMessage;
  List<PartnerRestaurant> _authorized = const [];
  PartnerRestaurant? _selected;
  List<PartnerOrder> _orders = const [];
  List<PartnerMember> _members = const [];

  @override
  bool get isLoading => _isLoading;

  @override
  String? get errorMessage => _errorMessage;

  @override
  List<PartnerRestaurant> get authorizedRestaurants =>
      List.unmodifiable(_authorized);

  @override
  PartnerRestaurant? get selectedRestaurant => _selected;

  @override
  List<PartnerOrder> get orders => List.unmodifiable(_orders);

  @override
  List<PartnerMember> get members => List.unmodifiable(_members);

  Future<void> _bootstrap() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final restSnap = await _firestore.collection('restaurants').get();
      final authList = <PartnerRestaurant>[];

      for (final doc in restSnap.docs) {
        try {
          final memberSnap = await _firestore
              .collection('restaurants')
              .doc(doc.id)
              .collection('members')
              .doc(uid)
              .get();
          final mData = memberSnap.data();
          final active = (mData?['active'] as bool?) ?? false;
          final roles = (mData?['roles'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toList();
          if (active && roles.contains('admin')) {
            authList.add(_parseRestaurant(doc.id, doc.data()));
          }
        } catch (_) {
          // No autorizado para este local.
        }
      }

      _authorized = authList;
      if (_authorized.isNotEmpty) {
        await selectRestaurant(_authorized.first.id);
      } else {
        _isLoading = false;
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = 'No se pudieron cargar tus restaurantes: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  Future<void> selectRestaurant(String restaurantId) async {
    await _restSub?.cancel();
    await _ordersSub?.cancel();
    await _membersSub?.cancel();

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final restRef = _firestore.collection('restaurants').doc(restaurantId);

    _restSub = restRef.snapshots().listen(
      (snap) {
        final data = snap.data();
        if (data == null) return;
        _selected = _parseRestaurant(snap.id, data);
        _authorized = _authorized
            .map((r) => r.id == snap.id ? _selected! : r)
            .toList(growable: false);
        _isLoading = false;
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('Error escuchando restaurante: $e');
        _errorMessage = 'Error al sincronizar el restaurante.';
        _isLoading = false;
        notifyListeners();
      },
    );

    _ordersSub = _firestore
        .collection('orders')
        .where('restaurantId', isEqualTo: restaurantId)
        .snapshots()
        .listen(
          (snap) {
            final parsed = snap.docs
                .map((doc) => _parseOrder(doc.id, doc.data()))
                .toList();
            parsed.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            _orders = parsed;
            notifyListeners();
          },
          onError: (Object e) {
            debugPrint('Error escuchando pedidos del local: $e');
          },
        );

    _membersSub = restRef.collection('members').snapshots().listen(
      (snap) {
        _members = snap.docs
            .map((doc) {
              final d = doc.data();
              final roles = (d['roles'] as List<dynamic>? ?? const [])
                  .map((e) => e.toString())
                  .toList();
              return PartnerMember(
                uid: doc.id,
                name: (d['name'] as String?) ?? 'Integrante',
                email: (d['email'] as String?) ?? '',
                roles: roles,
                active: (d['active'] as bool?) ?? true,
              );
            })
            .toList(growable: false);
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('Error escuchando miembros del local: $e');
      },
    );
  }

  DocumentReference<Map<String, dynamic>> _selectedRef() {
    final r = _selected;
    if (r == null) throw StateError('No hay restaurante seleccionado');
    return _firestore.collection('restaurants').doc(r.id);
  }

  @override
  Future<void> toggleReceiving(bool available) async {
    await _selectedRef().update({
      'available': available,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> addProduct({
    required String name,
    required String category,
    required int priceClp,
    required int stock,
    String emoji = '🍽️',
  }) async {
    final current = _selected;
    if (current == null) return;
    final next = [
      ...current.products,
      PartnerMenuItem(
        id: 'p${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        category: category.trim(),
        priceClp: priceClp,
        emoji: emoji,
        stock: stock,
      ),
    ];
    await _saveProducts(next);
  }

  @override
  Future<void> updateProduct(PartnerMenuItem item) async {
    final current = _selected;
    if (current == null) return;
    final next = current.products
        .map((p) => p.id == item.id ? item : p)
        .toList();
    await _saveProducts(next);
  }

  @override
  Future<void> deleteProduct(String productId) async {
    final current = _selected;
    if (current == null) return;
    final next = current.products.where((p) => p.id != productId).toList();
    await _saveProducts(next);
  }

  Future<void> _saveProducts(List<PartnerMenuItem> products) async {
    await _selectedRef().update({
      'products': products
          .map(
            (p) => {
              'id': p.id,
              'name': p.name,
              'category': p.category,
              'priceClp': p.priceClp,
              'emoji': p.emoji,
              'stock': p.stock,
              'available': p.available,
            },
          )
          .toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> updateCapacity({
    required int totalTables,
    required int altiroQuota,
    required int conventionalLoad,
    required int toleranceMin,
  }) async {
    await _selectedRef().update({
      'totalTables': totalTables,
      'altiroQuota': altiroQuota.clamp(0, totalTables),
      'conventionalLoad': conventionalLoad.clamp(0, totalTables),
      'toleranceMin': toleranceMin.clamp(15, 20),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> confirmArrival(String orderDocId) async {
    final callable = _functions.httpsCallable('registerArrivalAndDelivery');
    await callable.call<Map<String, dynamic>>({
      'orderId': orderDocId,
      'action': 'check_in',
    });
  }

  @override
  Future<void> sendLateNotice(String orderDocId) async {
    final callable = _functions.httpsCallable('registerArrivalAndDelivery');
    await callable.call<Map<String, dynamic>>({
      'orderId': orderDocId,
      'action': 'late_notice',
    });
  }

  @override
  Future<void> closeNoShow(String orderDocId, {required String reason}) async {
    final callable = _functions.httpsCallable('registerArrivalAndDelivery');
    await callable.call<Map<String, dynamic>>({
      'orderId': orderDocId,
      'action': 'close_no_show',
      'reason': reason,
    });
  }

  @override
  Future<void> markOrderDelivered(String orderDocId) async {
    final callable = _functions.httpsCallable('registerArrivalAndDelivery');
    await callable.call<Map<String, dynamic>>({
      'orderId': orderDocId,
      'action': 'deliver',
    });
  }

  @override
  Future<String> requestPremiumCheckout() async {
    final r = _selected;
    if (r == null) throw StateError('No hay restaurante seleccionado');
    final callable = _functions.httpsCallable('managePremiumSubscription');
    final res = await callable.call<Map<String, dynamic>>({
      'rid': r.id,
      'action': 'create_checkout',
    });
    final data = Map<String, dynamic>.from(res.data);
    return (data['checkoutUrl'] as String?) ?? '';
  }

  @override
  Future<void> cancelPremiumRenewal() async {
    final r = _selected;
    if (r == null) throw StateError('No hay restaurante seleccionado');
    final callable = _functions.httpsCallable('managePremiumSubscription');
    await callable.call<Map<String, dynamic>>({
      'rid': r.id,
      'action': 'cancel_renewal',
    });
  }

  @override
  Future<void> replyToReview({
    required String reviewId,
    required String reply,
  }) async {
    final current = _selected;
    if (current == null) return;
    final next = current.reviews
        .map((rev) => rev.id == reviewId ? rev.copyWith(reply: reply.trim()) : rev)
        .toList();
    await _selectedRef().update({
      'reviews': next
          .map(
            (rev) => {
              'id': rev.id,
              'author': rev.author,
              'stars': rev.stars,
              'text': rev.text,
              'reply': rev.reply,
              if (rev.orderId != null) 'orderId': rev.orderId,
            },
          )
          .toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> addTeamMember({
    required String uid,
    required String name,
    required String email,
    required List<String> roles,
  }) async {
    await _selectedRef().collection('members').doc(uid).set({
      'uid': uid,
      'name': name.trim(),
      'email': email.trim(),
      'roles': roles,
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> toggleMemberActive(String memberUid, bool active) async {
    await _selectedRef().collection('members').doc(memberUid).update({
      'active': active,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> toggleMemberKitchenRole(
    String memberUid,
    bool hasKitchen,
  ) async {
    final member = _members.firstWhere((m) => m.uid == memberUid);
    final nextRoles = List<String>.from(member.roles);
    if (hasKitchen && !nextRoles.contains('kitchen')) {
      nextRoles.add('kitchen');
    } else if (!hasKitchen) {
      nextRoles.remove('kitchen');
    }
    await _selectedRef().collection('members').doc(memberUid).update({
      'roles': nextRoles,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  PartnerRestaurant _parseRestaurant(String id, Map<String, dynamic> data) {
    final rawProducts = (data['products'] as List<dynamic>? ?? const []);
    final rawReviews = (data['reviews'] as List<dynamic>? ?? const []);

    return PartnerRestaurant(
      id: id,
      name: (data['name'] as String?) ?? id,
      type: (data['type'] as String?) ?? '',
      emoji: (data['emoji'] as String?) ?? '🍽️',
      description: (data['description'] as String?) ?? '',
      available: (data['available'] as bool?) ?? true,
      approved: (data['approved'] as bool?) ?? true,
      premium: (data['premium'] as bool?) ?? false,
      totalTables: (data['totalTables'] as num?)?.toInt() ?? 10,
      altiroQuota: (data['altiroQuota'] as num?)?.toInt() ?? 4,
      conventionalLoad: (data['conventionalLoad'] as num?)?.toInt() ?? 0,
      toleranceMin: (data['toleranceMin'] as num?)?.toInt() ?? 15,
      products: rawProducts.whereType<Map<String, dynamic>>().map((p) {
        return PartnerMenuItem(
          id: (p['id'] as String?) ?? '',
          name: (p['name'] as String?) ?? '',
          category: (p['category'] as String?) ?? 'Carta',
          priceClp: (p['priceClp'] as num?)?.toInt() ?? 0,
          emoji: (p['emoji'] as String?) ?? '🍽️',
          stock: (p['stock'] as num?)?.toInt() ?? 20,
          available: (p['available'] as bool?) ?? true,
        );
      }).toList(),
      reviews: rawReviews.whereType<Map<String, dynamic>>().map((rev) {
        return PartnerReview(
          id: (rev['id'] as String?) ?? '',
          author: (rev['author'] as String?) ?? 'Comensal',
          stars: (rev['stars'] as num?)?.toInt() ?? 5,
          text: (rev['text'] as String?) ?? '',
          reply: (rev['reply'] as String?) ?? '',
          orderId: rev['orderId'] as String?,
        );
      }).toList(),
    );
  }

  PartnerOrder _parseOrder(String docId, Map<String, dynamic> data) {
    final rawCreated = data['createdAt'] ?? data['createdAtMs'];
    final DateTime createdAt;
    if (rawCreated is Timestamp) {
      createdAt = rawCreated.toDate();
    } else if (rawCreated is num) {
      createdAt = DateTime.fromMillisecondsSinceEpoch(rawCreated.toInt());
    } else {
      createdAt = DateTime.now();
    }
    final rawItems = (data['items'] as List<dynamic>? ?? const []);
    final summary = rawItems
        .whereType<Map<String, dynamic>>()
        .map((i) => '${i['quantity'] ?? 1} × ${i['name'] ?? ''}')
        .join(', ');

    return PartnerOrder(
      docId: docId,
      orderCode: (data['orderCode'] as String?) ?? '#$docId',
      restaurantId: (data['restaurantId'] as String?) ?? '',
      arrivalTime: (data['arrivalTime'] as String?) ?? '13:15',
      isPickup: (data['modality'] as String?) == 'pickup',
      partySize: (data['partySize'] as num?)?.toInt() ?? 1,
      itemsSummary: summary.isEmpty ? 'Sin detalle' : summary,
      totalClp: (data['totalClp'] as num?)?.toInt() ?? 0,
      status: (data['status'] as String?) ?? 'confirmed',
      paymentStatus: (data['paymentStatus'] as String?) ?? 'confirmed',
      arrived: (data['arrived'] as bool?) ?? false,
      createdAt: createdAt,
    );
  }

  @override
  void dispose() {
    _restSub?.cancel();
    _ordersSub?.cancel();
    _membersSub?.cancel();
    super.dispose();
  }
}
