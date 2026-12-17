import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/altiro_toast.dart';
import '../../../core/utils/text_normalizer.dart';
import '../../../core/widgets/altiro_notice.dart';
import '../../../core/widgets/altiro_pill.dart';
import '../../../theme/altiro_tokens.dart';
import '../domain/order_models.dart';
import '../domain/orders_repository.dart';

/// Detalle y seguimiento de un pedido (fiel a `orderPage()` del HTML V5.2).
class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({
    super.key,
    required this.orderId,
    required this.ordersRepository,
    required this.onBack,
    required this.onOpenRestaurantMap,
    required this.onOpenReview,
  });

  final String orderId;
  final OrdersRepository ordersRepository;
  final VoidCallback onBack;
  final ValueChanged<String> onOpenRestaurantMap;
  final ValueChanged<AltiroOrder> onOpenReview;

  Future<void> _confirmCancel(BuildContext context, AltiroOrder order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Cancelar reserva',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w900),
        ),
        content: Text(
          '¿Deseas cancelar el pedido ${order.id} en ${order.restaurantName}? La cancelación gratuita aplica hasta 15 min antes de la llegada y sin preparación iniciada.',
          style: GoogleFonts.nunito(fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Volver'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AltiroColors.accentCoral,
            ),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ordersRepository.cancelOrder(order.id);
      if (context.mounted) {
        showAltiroToast(context, 'Pedido ${order.id} cancelado.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ordersRepository,
      builder: (context, _) {
        final order = ordersRepository.getById(orderId);
        if (order == null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'No encontramos este pedido.',
                  style: GoogleFonts.nunito(color: AltiroColors.muted),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: onBack,
                  child: const Text('← Mis pedidos'),
                ),
              ],
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AltiroSpacing.content),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OutlinedButton(
                onPressed: onBack,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                child: const Text('← Mis pedidos'),
              ),
              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pedido ${order.id}',
                    style: GoogleFonts.nunito(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AltiroColors.ink,
                    ),
                  ),
                  if (order.status == OrderStatus.cancelled)
                    const AltiroPill(
                      label: 'Cancelado',
                      variant: AltiroPillVariant.red,
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${order.restaurantEmoji} ${order.restaurantName} · ${order.formattedReservationDate} · Llegada ${order.arrivalTime}',
                style: GoogleFonts.nunito(
                  fontSize: 12.6,
                  color: AltiroColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),

              // Barra de estados (.state-list)
              if (order.status != OrderStatus.cancelled) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    for (final step in OrderStatus.progressSteps)
                      _StateStepChip(
                        label: step.label,
                        active: step.stepIndex <= order.status.stepIndex,
                      ),
                  ],
                ),
              ],

              const AltiroNotice(
                child: Text(
                  'El estado se actualiza cuando el personal de cocina lo modifica desde altiro KDS. El comensal no controla la preparación.',
                ),
              ),

              // Desglose por persona (.groups-card)
              for (var i = 0; i < order.guestNames.length; i++)
                _OrderGuestCard(
                  guestName: order.guestNames[i],
                  items: order.items
                      .where((item) => item.personIndex == i)
                      .toList(),
                ),

              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total',
                    style: GoogleFonts.nunito(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: AltiroColors.ink,
                    ),
                  ),
                  Text(
                    formatClp(order.totalClp),
                    style: GoogleFonts.nunito(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AltiroColors.primaryDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => onOpenRestaurantMap(order.restaurantId),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                  child: const Text('⌖ Ver ubicación y distancia'),
                ),
              ),

              if (order.canRequestCancellation) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    key: const Key('cancel-order-btn'),
                    onPressed: () => _confirmCancel(context, order),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AltiroColors.accentCoral,
                      side: const BorderSide(color: Color(0xFFF3B8AE)),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    child: const Text('Solicitar cancelación'),
                  ),
                ),
              ],

              if (order.status == OrderStatus.delivered && !order.reviewed) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => onOpenReview(order),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    child: const Text('★ Evaluar experiencia'),
                  ),
                ),
              ],

              if (order.reviewed)
                const AltiroNotice(
                  child: Text('✓ Ya calificaste este pedido.'),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _StateStepChip extends StatelessWidget {
  const _StateStepChip({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFDAF0DF) : const Color(0xFFF0F3EF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: GoogleFonts.nunito(
          fontSize: 11,
          fontWeight: active ? FontWeight.w900 : FontWeight.w600,
          color: active ? const Color(0xFF2C7544) : const Color(0xFF738479),
        ),
      ),
    );
  }
}

class _OrderGuestCard extends StatelessWidget {
  const _OrderGuestCard({
    required this.guestName,
    required this.items,
  });

  final String guestName;
  final List<CartItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 4.5),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AltiroRadii.notice),
        border: Border.all(color: const Color(0xFFD9E7DC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '👤 $guestName',
            style: GoogleFonts.nunito(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: AltiroColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          if (items.isEmpty)
            Text(
              'Sin platos',
              style: GoogleFonts.nunito(
                fontSize: 12,
                color: AltiroColors.muted,
              ),
            )
          else
            for (final item in items)
              Text(
                '${item.quantity} × ${item.name}${item.note.trim().isNotEmpty ? ' · ${item.note.trim()}' : ''}',
                style: GoogleFonts.nunito(
                  fontSize: 12.2,
                  color: AltiroColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
        ],
      ),
    );
  }
}
