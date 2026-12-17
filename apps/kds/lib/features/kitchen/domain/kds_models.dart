enum KdsTicketStatus {
  confirmed('Por preparar', 'Iniciar preparación'),
  preparing('En preparación', 'Marcar pedido listo'),
  ready('Listo para servir', 'Confirmar entrega'),
  delivered('Entregado', '');

  const KdsTicketStatus(this.badgeLabel, this.nextActionLabel);

  final String badgeLabel;
  final String nextActionLabel;

  KdsTicketStatus? get nextStatus {
    return switch (this) {
      KdsTicketStatus.confirmed => KdsTicketStatus.preparing,
      KdsTicketStatus.preparing => KdsTicketStatus.ready,
      KdsTicketStatus.ready => KdsTicketStatus.delivered,
      KdsTicketStatus.delivered => null,
    };
  }

  bool get isActive => this != KdsTicketStatus.delivered;
}

enum KdsConnectionState { live, cached, offline }

class KdsRestaurantOption {
  const KdsRestaurantOption({
    required this.id,
    required this.name,
    required this.emoji,
    required this.available,
  });

  final String id;
  final String name;
  final String emoji;
  final bool available;
}

/// Ítem operacional de cocina: sin precios ni datos financieros.
class KdsTicketItem {
  const KdsTicketItem({
    required this.name,
    required this.quantity,
    required this.personIndex,
    this.note = '',
  });

  final String name;
  final int quantity;
  final int personIndex;
  final String note;
}

/// Proyección mínima de comanda para cocina (Guía V2.0 secc. 12: sin valores ni contacto).
class KdsTicket {
  const KdsTicket({
    required this.docId,
    required this.orderCode,
    required this.restaurantId,
    required this.arrivalTime,
    required this.startTargetTime,
    required this.isPickup,
    required this.partySize,
    required this.guestNames,
    required this.items,
    required this.status,
    required this.createdAt,
    this.version = 1,
  });

  final String docId;
  final String orderCode;
  final String restaurantId;
  final String arrivalTime;
  final String startTargetTime;
  final bool isPickup;
  final int partySize;
  final List<String> guestNames;
  final List<KdsTicketItem> items;
  final KdsTicketStatus status;
  final DateTime createdAt;
  final int version;

  String get modalityLabel => isPickup
      ? 'Retiro en local'
      : 'Mesa para $partySize persona${partySize == 1 ? '' : 's'}';

  /// Clave numérica de ordenamiento por inicio objetivo (minutos desde 00:00).
  int get priorityMinutes {
    final parts = startTargetTime.split(':');
    if (parts.length != 2) return 24 * 60;
    final h = int.tryParse(parts[0]) ?? 23;
    final m = int.tryParse(parts[1]) ?? 59;
    return h * 60 + m;
  }

  KdsTicket copyWith({KdsTicketStatus? status}) {
    return KdsTicket(
      docId: docId,
      orderCode: orderCode,
      restaurantId: restaurantId,
      arrivalTime: arrivalTime,
      startTargetTime: startTargetTime,
      isPickup: isPickup,
      partySize: partySize,
      guestNames: guestNames,
      items: items,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}

/// Calcula hora de inicio objetivo = llegada - 20 min (15 min prep + 5 min margen inicial).
String computeStartTargetTime(String arrivalTime, {int leadMinutes = 20}) {
  final parts = arrivalTime.split(':');
  if (parts.length != 2) return arrivalTime;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return arrivalTime;
  var total = h * 60 + m - leadMinutes;
  if (total < 0) total += 24 * 60;
  final sh = (total ~/ 60).toString().padLeft(2, '0');
  final sm = (total % 60).toString().padLeft(2, '0');
  return '$sh:$sm';
}
