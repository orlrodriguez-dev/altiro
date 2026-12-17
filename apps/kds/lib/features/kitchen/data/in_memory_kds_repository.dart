import '../domain/kds_models.dart';
import '../domain/kds_repository.dart';

/// Implementación en memoria para widget tests de altiro KDS.
class InMemoryKdsRepository extends KdsRepository {
  InMemoryKdsRepository({
    List<KdsRestaurantOption>? restaurants,
    List<KdsTicket>? tickets,
  }) : _restaurants = List<KdsRestaurantOption>.from(
         restaurants ??
             const [
               KdsRestaurantOption(
                 id: 'burger',
                 name: 'Burger Master',
                 emoji: '🍔',
                 available: true,
               ),
             ],
       ),
       _tickets = List<KdsTicket>.from(tickets ?? const []) {
    if (_restaurants.isNotEmpty) {
      _selected = _restaurants.first;
    }
    _lastSyncedAt = DateTime.now();
  }

  final List<KdsRestaurantOption> _restaurants;
  final List<KdsTicket> _tickets;
  KdsRestaurantOption? _selected;
  DateTime? _lastSyncedAt;
  bool _isRefreshing = false;

  @override
  bool get isLoading => false;

  @override
  bool get isRefreshing => _isRefreshing;

  @override
  String? get errorMessage => null;

  @override
  KdsConnectionState get connectionState => KdsConnectionState.live;

  @override
  DateTime? get lastSyncedAt => _lastSyncedAt;

  @override
  List<KdsRestaurantOption> get authorizedRestaurants =>
      List.unmodifiable(_restaurants);

  @override
  List<KdsRestaurantOption> get allRestaurantsForStagingLink =>
      List.unmodifiable(_restaurants);

  @override
  KdsRestaurantOption? get selectedRestaurant => _selected;

  @override
  List<KdsTicket> get activeTickets {
    final rid = _selected?.id;
    final list = _tickets
        .where((t) => t.restaurantId == rid && t.status.isActive)
        .toList();
    list.sort((a, b) => a.priorityMinutes.compareTo(b.priorityMinutes));
    return list;
  }

  @override
  Future<void> selectRestaurant(String restaurantId) async {
    _selected = _restaurants.firstWhere(
      (r) => r.id == restaurantId,
      orElse: () => _restaurants.first,
    );
    notifyListeners();
  }

  @override
  Future<void> refreshFromServer() async {
    _isRefreshing = true;
    notifyListeners();
    _lastSyncedAt = DateTime.now();
    _isRefreshing = false;
    notifyListeners();
  }

  @override
  Future<void> advanceTicketStatus(KdsTicket ticket) async {
    final next = ticket.status.nextStatus;
    if (next == null) return;
    final idx = _tickets.indexWhere((t) => t.docId == ticket.docId);
    if (idx < 0) return;
    _tickets[idx] = _tickets[idx].copyWith(status: next);
    notifyListeners();
  }

  @override
  Future<void> linkKitchenRoleInStaging(String restaurantId) async {
    await selectRestaurant(restaurantId);
  }
}
