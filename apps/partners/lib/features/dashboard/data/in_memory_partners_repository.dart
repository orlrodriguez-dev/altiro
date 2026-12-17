import '../domain/partners_models.dart';
import '../domain/partners_repository.dart';

/// Implementación en memoria de PartnersRepository exclusiva para widget tests.
class InMemoryPartnersRepository extends PartnersRepository {
  InMemoryPartnersRepository({
    PartnerRestaurant? initialRestaurant,
    List<PartnerOrder>? initialOrders,
    List<PartnerMember>? initialMembers,
  }) {
    final r =
        initialRestaurant ??
        const PartnerRestaurant(
          id: 'burger',
          name: 'Burger Master',
          type: 'Hamburguesas y papas',
          emoji: '🍔',
          description: 'Hamburguesas al plato',
          available: true,
          approved: true,
          premium: false,
          totalTables: 10,
          altiroQuota: 4,
          conventionalLoad: 3,
          toleranceMin: 15,
          products: [
            PartnerMenuItem(
              id: 'b1',
              name: 'Hamburguesa clásica',
              category: 'Hamburguesas',
              priceClp: 6990,
              emoji: '🍔',
              stock: 20,
            ),
          ],
          reviews: [
            PartnerReview(
              id: 'r1',
              author: 'Camila P.',
              stars: 5,
              text: 'Excelente atención y puntualidad.',
            ),
          ],
        );
    _restaurants = [r];
    _selected = r;
    _orders = List<PartnerOrder>.from(
      initialOrders ??
          [
            PartnerOrder(
              docId: 'ALT-1027',
              orderCode: '#ALT-1027',
              restaurantId: r.id,
              arrivalTime: '13:15',
              isPickup: false,
              partySize: 2,
              itemsSummary: '1 × Hamburguesa clásica, 1 × Papas fritas',
              totalClp: 9480,
              status: 'preparing',
              paymentStatus: 'confirmed',
              arrived: false,
              createdAt: DateTime(2026, 12, 17, 12, 40),
            ),
          ],
    );
    _members = List<PartnerMember>.from(
      initialMembers ??
          const [
            PartnerMember(
              uid: 'admin-uid',
              name: 'Admin Local',
              email: 'admin@burgermaster.cl',
              roles: ['admin', 'kitchen'],
              active: true,
            ),
          ],
    );
  }

  late List<PartnerRestaurant> _restaurants;
  PartnerRestaurant? _selected;
  late List<PartnerOrder> _orders;
  late List<PartnerMember> _members;

  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  List<PartnerRestaurant> get authorizedRestaurants =>
      List.unmodifiable(_restaurants);

  @override
  PartnerRestaurant? get selectedRestaurant => _selected;

  @override
  List<PartnerOrder> get orders => List.unmodifiable(_orders);

  @override
  List<PartnerMember> get members => List.unmodifiable(_members);

  @override
  Future<void> selectRestaurant(String restaurantId) async {
    _selected = _restaurants.firstWhere((r) => r.id == restaurantId);
    notifyListeners();
  }

  @override
  Future<void> toggleReceiving(bool available) async {
    _selected = _selected?.copyWith(available: available);
    notifyListeners();
  }

  @override
  Future<void> addProduct({
    required String name,
    required String category,
    required int priceClp,
    required int stock,
    String emoji = '🍽️',
  }) async {
    final r = _selected;
    if (r == null) return;
    _selected = r.copyWith(
      products: [
        ...r.products,
        PartnerMenuItem(
          id: 'p${r.products.length + 1}',
          name: name.trim(),
          category: category.trim(),
          priceClp: priceClp,
          emoji: emoji,
          stock: stock,
        ),
      ],
    );
    notifyListeners();
  }

  @override
  Future<void> updateProduct(PartnerMenuItem item) async {
    final r = _selected;
    if (r == null) return;
    _selected = r.copyWith(
      products: r.products.map((p) => p.id == item.id ? item : p).toList(),
    );
    notifyListeners();
  }

  @override
  Future<void> deleteProduct(String productId) async {
    final r = _selected;
    if (r == null) return;
    _selected = r.copyWith(
      products: r.products.where((p) => p.id != productId).toList(),
    );
    notifyListeners();
  }

  @override
  Future<void> updateCapacity({
    required int totalTables,
    required int altiroQuota,
    required int conventionalLoad,
    required int toleranceMin,
  }) async {
    _selected = _selected?.copyWith(
      totalTables: totalTables,
      altiroQuota: altiroQuota,
      conventionalLoad: conventionalLoad,
      toleranceMin: toleranceMin,
    );
    notifyListeners();
  }

  @override
  Future<void> confirmArrival(String orderDocId) async {
    _orders = _orders
        .map((o) => o.docId == orderDocId ? o.copyWith(arrived: true) : o)
        .toList();
    notifyListeners();
  }

  @override
  Future<void> sendLateNotice(String orderDocId) async {
    notifyListeners();
  }

  @override
  Future<void> closeNoShow(String orderDocId, {required String reason}) async {
    _orders = _orders
        .map(
          (o) => o.docId == orderDocId
              ? o.copyWith(status: 'closed_no_show')
              : o,
        )
        .toList();
    notifyListeners();
  }

  @override
  Future<void> markOrderDelivered(String orderDocId) async {
    _orders = _orders
        .map((o) => o.docId == orderDocId ? o.copyWith(status: 'delivered') : o)
        .toList();
    notifyListeners();
  }

  @override
  Future<String> requestPremiumCheckout() async {
    return 'https://webpay3gint.transbank.cl/webpayserver/initTransaction?token_ws=test';
  }

  @override
  Future<void> cancelPremiumRenewal() async {
    notifyListeners();
  }

  @override
  Future<void> replyToReview({
    required String reviewId,
    required String reply,
  }) async {
    final r = _selected;
    if (r == null) return;
    _selected = r.copyWith(
      reviews: r.reviews
          .map((rev) => rev.id == reviewId ? rev.copyWith(reply: reply) : rev)
          .toList(),
    );
    notifyListeners();
  }

  @override
  Future<void> addTeamMember({
    required String uid,
    required String name,
    required String email,
    required List<String> roles,
  }) async {
    _members.add(
      PartnerMember(
        uid: uid,
        name: name,
        email: email,
        roles: roles,
        active: true,
      ),
    );
    notifyListeners();
  }

  @override
  Future<void> toggleMemberActive(String memberUid, bool active) async {
    _members = _members
        .map((m) => m.uid == memberUid ? m.copyWith(active: active) : m)
        .toList();
    notifyListeners();
  }

  @override
  Future<void> toggleMemberKitchenRole(
    String memberUid,
    bool hasKitchen,
  ) async {
    _members = _members.map((m) {
      if (m.uid != memberUid) return m;
      final next = List<String>.from(m.roles);
      if (hasKitchen && !next.contains('kitchen')) next.add('kitchen');
      if (!hasKitchen) next.remove('kitchen');
      return m.copyWith(roles: next);
    }).toList();
    notifyListeners();
  }
}
