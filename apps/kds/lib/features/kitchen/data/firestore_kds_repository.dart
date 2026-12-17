import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../domain/kds_models.dart';
import '../domain/kds_repository.dart';

/// Repositorio KDS real sobre Cloud Firestore (`altiro-staging`).
/// Escucha únicamente pedidos pagados (`paymentStatus == 'confirmed'`) del local autorizado.
class FirestoreKdsRepository extends KdsRepository {
  FirestoreKdsRepository({
    required this.uid,
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance {
    _bootstrap();
  }

  final String uid;
  final FirebaseFirestore _firestore;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ordersSub;

  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;
  KdsConnectionState _connectionState = KdsConnectionState.live;
  DateTime? _lastSyncedAt;

  List<KdsRestaurantOption> _authorizedRestaurants = const [];
  List<KdsRestaurantOption> _allRestaurants = const [];
  KdsRestaurantOption? _selectedRestaurant;
  List<KdsTicket> _activeTickets = const [];

  @override
  bool get isLoading => _isLoading;

  @override
  bool get isRefreshing => _isRefreshing;

  @override
  String? get errorMessage => _errorMessage;

  @override
  KdsConnectionState get connectionState => _connectionState;

  @override
  DateTime? get lastSyncedAt => _lastSyncedAt;

  @override
  List<KdsRestaurantOption> get authorizedRestaurants =>
      List.unmodifiable(_authorizedRestaurants);

  @override
  List<KdsRestaurantOption> get allRestaurantsForStagingLink =>
      List.unmodifiable(_allRestaurants);

  @override
  KdsRestaurantOption? get selectedRestaurant => _selectedRestaurant;

  @override
  List<KdsTicket> get activeTickets => List.unmodifiable(_activeTickets);

  Future<void> _bootstrap() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final restSnap = await _firestore.collection('restaurants').get();
      final all = <KdsRestaurantOption>[];
      final authorized = <KdsRestaurantOption>[];

      for (final doc in restSnap.docs) {
        final data = doc.data();
        final option = KdsRestaurantOption(
          id: doc.id,
          name: (data['name'] as String?) ?? doc.id,
          emoji: (data['emoji'] as String?) ?? '🍽️',
          available: (data['available'] as bool?) ?? true,
        );
        all.add(option);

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
          if (active && roles.contains('kitchen')) {
            authorized.add(option);
          }
        } catch (_) {
          // Sin membresía en este local.
        }
      }

      _allRestaurants = all;
      _authorizedRestaurants = authorized;

      if (_authorizedRestaurants.isNotEmpty) {
        await selectRestaurant(_authorizedRestaurants.first.id);
      } else {
        _isLoading = false;
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = 'No se pudo cargar la configuración de cocina: $e';
      _connectionState = KdsConnectionState.offline;
      _isLoading = false;
      notifyListeners();
    }
  }

  Query<Map<String, dynamic>> _ordersQuery(String restaurantId) {
    return _firestore
        .collection('orders')
        .where('restaurantId', isEqualTo: restaurantId)
        .where('paymentStatus', isEqualTo: 'confirmed');
  }

  @override
  Future<void> selectRestaurant(String restaurantId) async {
    final target = _authorizedRestaurants.firstWhere(
      (r) => r.id == restaurantId,
      orElse: () => _authorizedRestaurants.first,
    );

    await _ordersSub?.cancel();
    _ordersSub = null;

    _selectedRestaurant = target;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _ordersSub = _ordersQuery(target.id)
        .snapshots(includeMetadataChanges: true)
        .listen(
          (snapshot) {
            _activeTickets = _parseActiveTickets(snapshot.docs);
            _connectionState = snapshot.metadata.isFromCache
                ? KdsConnectionState.cached
                : KdsConnectionState.live;
            if (!snapshot.metadata.isFromCache) {
              _lastSyncedAt = DateTime.now();
            }
            _errorMessage = null;
            _isLoading = false;
            notifyListeners();
          },
          onError: (Object error) {
            debugPrint('Error en listener KDS: $error');
            _connectionState = KdsConnectionState.offline;
            _errorMessage =
                'No se pudo sincronizar las comandas. Usa Actualizar para reintentar.';
            _isLoading = false;
            notifyListeners();
          },
        );
  }

  @override
  Future<void> refreshFromServer() async {
    final selected = _selectedRestaurant;
    if (selected == null || _isRefreshing) return;

    _isRefreshing = true;
    notifyListeners();

    try {
      final result = await _ordersQuery(
        selected.id,
      ).get(const GetOptions(source: Source.server));
      _activeTickets = _parseActiveTickets(result.docs);
      _connectionState = KdsConnectionState.live;
      _lastSyncedAt = DateTime.now();
      _errorMessage = null;
    } catch (e) {
      debugPrint('Error en actualización manual KDS: $e');
      _connectionState = KdsConnectionState.offline;
      _errorMessage =
          'Sin conexión con el servidor. Mostrando última vista disponible.';
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  @override
  Future<void> advanceTicketStatus(KdsTicket ticket) async {
    final next = ticket.status.nextStatus;
    if (next == null) return;
    if (_connectionState == KdsConnectionState.offline) {
      _errorMessage =
          'No se permiten cambios de estado sin conexión. Pulsa Actualizar primero.';
      notifyListeners();
      return;
    }

    final updates = <String, Object?>{
      'status': next.name,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (next == KdsTicketStatus.preparing) {
      updates['prepStartedAt'] = FieldValue.serverTimestamp();
    } else if (next == KdsTicketStatus.delivered) {
      updates['closedAt'] = FieldValue.serverTimestamp();
    }

    await _firestore.collection('orders').doc(ticket.docId).update(updates);
  }

  @override
  Future<void> linkKitchenRoleInStaging(String restaurantId) async {
    await _firestore
        .collection('restaurants')
        .doc(restaurantId)
        .collection('members')
        .doc(uid)
        .set({
          'roles': ['kitchen'],
          'active': true,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

    await _bootstrap();
  }

  List<KdsTicket> _parseActiveTickets(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final parsed = <KdsTicket>[];
    for (final doc in docs) {
      final data = doc.data();
      final statusName = (data['status'] as String?) ?? 'confirmed';
      if (statusName == 'cancelled' || statusName == 'delivered') continue;

      final status = KdsTicketStatus.values.firstWhere(
        (s) => s.name == statusName,
        orElse: () => KdsTicketStatus.confirmed,
      );
      if (!status.isActive) continue;

      final arrivalTime = (data['arrivalTime'] as String?) ?? '13:15';
      final createdTs = data['createdAt'];
      final createdAt = createdTs is Timestamp
          ? createdTs.toDate()
          : DateTime.now();

      final rawItems = (data['items'] as List<dynamic>? ?? const []);
      final items = rawItems.whereType<Map<String, dynamic>>().map((i) {
        return KdsTicketItem(
          name: (i['name'] as String?) ?? '',
          quantity: (i['quantity'] as num?)?.toInt() ?? 1,
          personIndex: (i['personIndex'] as num?)?.toInt() ?? 0,
          note: (i['note'] as String?) ?? '',
        );
      }).toList();

      final rawGuests = (data['guestNames'] as List<dynamic>? ?? const []);
      final guestNames = rawGuests.map((e) => e.toString()).toList();

      parsed.add(
        KdsTicket(
          docId: doc.id,
          orderCode: (data['orderCode'] as String?) ?? '#${doc.id}',
          restaurantId: (data['restaurantId'] as String?) ?? '',
          arrivalTime: arrivalTime,
          startTargetTime: computeStartTargetTime(arrivalTime),
          isPickup: (data['modality'] as String?) == 'pickup',
          partySize: (data['partySize'] as num?)?.toInt() ?? 1,
          guestNames: guestNames.isEmpty ? const ['Persona 1'] : guestNames,
          items: items,
          status: status,
          createdAt: createdAt,
        ),
      );
    }

    parsed.sort((a, b) {
      final byPriority = a.priorityMinutes.compareTo(b.priorityMinutes);
      if (byPriority != 0) return byPriority;
      return a.createdAt.compareTo(b.createdAt);
    });
    return parsed;
  }

  @override
  void dispose() {
    _ordersSub?.cancel();
    super.dispose();
  }
}
