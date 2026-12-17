import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import '../../../core/config/firebase_emulators_config.dart';
import '../domain/kds_models.dart';
import '../domain/kds_repository.dart';

/// Repositorio KDS real sobre Cloud Firestore (`kds_tickets`, proyección mínima sin precios)
/// y Cloud Functions (`advanceKdsTicketStatus`).
class FirestoreKdsRepository extends KdsRepository {
  FirestoreKdsRepository({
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

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ticketsSub;

  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;
  KdsConnectionState _connectionState = KdsConnectionState.live;
  DateTime? _lastSyncedAt;

  List<KdsRestaurantOption> _authorizedRestaurants = const [];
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
  KdsRestaurantOption? get selectedRestaurant => _selectedRestaurant;

  @override
  List<KdsTicket> get activeTickets => List.unmodifiable(_activeTickets);

  Future<void> _bootstrap() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final restSnap = await _firestore.collection('restaurants').get();
      final authorized = <KdsRestaurantOption>[];

      for (final doc in restSnap.docs) {
        final data = doc.data();
        final option = KdsRestaurantOption(
          id: doc.id,
          name: (data['name'] as String?) ?? doc.id,
          emoji: (data['emoji'] as String?) ?? '🍽️',
          available: (data['available'] as bool?) ?? true,
        );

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

  /// Proyección mínima `kds_tickets` (Guía V2.0 secc. 05 y 12: solo comandas pagadas, sin valores).
  Query<Map<String, dynamic>> _ticketsQuery(String restaurantId) {
    return _firestore
        .collection('kds_tickets')
        .where('rid', isEqualTo: restaurantId);
  }

  @override
  Future<void> selectRestaurant(String restaurantId) async {
    final target = _authorizedRestaurants.firstWhere(
      (r) => r.id == restaurantId,
      orElse: () => _authorizedRestaurants.first,
    );

    await _ticketsSub?.cancel();
    _ticketsSub = null;

    _selectedRestaurant = target;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _ticketsSub = _ticketsQuery(target.id)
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
      final result = await _ticketsQuery(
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

    final callable = _functions.httpsCallable('advanceKdsTicketStatus');
    await callable.call<Map<String, dynamic>>({
      'orderId': ticket.docId,
      'nextStatus': next.name,
      'expectedVersion': ticket.version,
    });
  }

  List<KdsTicket> _parseActiveTickets(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final parsed = <KdsTicket>[];
    for (final doc in docs) {
      final data = doc.data();
      final stateName = (data['state'] as String?) ?? 'confirmed';
      if (stateName == 'cancelled' ||
          stateName == 'delivered' ||
          stateName == 'closed_no_show') {
        continue;
      }

      final status = KdsTicketStatus.values.firstWhere(
        (s) => s.name == stateName,
        orElse: () => KdsTicketStatus.confirmed,
      );
      if (!status.isActive) continue;

      final arrivalTime = (data['arrivalTime'] as String?) ?? '13:15';
      final startTargetTime =
          (data['startTargetTime'] as String?) ??
          computeStartTargetTime(arrivalTime);

      final rawUpdated = data['updatedAtMs'];
      final createdAt = rawUpdated is num
          ? DateTime.fromMillisecondsSinceEpoch(rawUpdated.toInt())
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
          docId: (data['orderId'] as String?) ?? doc.id,
          orderCode: (data['orderCode'] as String?) ?? '#${doc.id}',
          restaurantId: (data['rid'] as String?) ?? '',
          arrivalTime: arrivalTime,
          startTargetTime: startTargetTime,
          isPickup: (data['modality'] as String?) == 'pickup',
          partySize: (data['partySize'] as num?)?.toInt() ?? 1,
          guestNames: guestNames.isEmpty ? const ['Persona 1'] : guestNames,
          items: items,
          status: status,
          createdAt: createdAt,
          version: (data['version'] as num?)?.toInt() ?? 1,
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
    _ticketsSub?.cancel();
    super.dispose();
  }
}
