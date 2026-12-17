import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/text_normalizer.dart';
import '../../../core/widgets/altiro_pill.dart';
import '../../../theme/altiro_tokens.dart';
import '../domain/order_models.dart';
import '../domain/orders_repository.dart';

/// Pantalla "Mis pedidos" separando pedidos activos e historial (fiel a V5.2).
class OrdersListScreen extends StatelessWidget {
  const OrdersListScreen({
    super.key,
    required this.ordersRepository,
    required this.onSelectOrder,
  });

  final OrdersRepository ordersRepository;
  final ValueChanged<String> onSelectOrder;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ordersRepository,
      builder: (context, _) {
        final active = ordersRepository.activeOrders;
        final past = ordersRepository.pastOrders;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AltiroSpacing.content),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Mis pedidos',
                style: GoogleFonts.nunito(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AltiroColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Tus reservas y pedidos se muestran desde el momento de la confirmación.',
                style: GoogleFonts.nunito(
                  fontSize: 12.6,
                  color: AltiroColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),

              Text(
                'Pedidos activos (${active.length})',
                style: GoogleFonts.nunito(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                  color: AltiroColors.ink,
                ),
              ),
              const SizedBox(height: 8),

              if (active.isEmpty)
                const _EmptyOrdersBox(message: 'No tienes pedidos activos.')
              else
                for (final order in active)
                  _OrderSummaryCard(
                    order: order,
                    onTap: () => onSelectOrder(order.id),
                  ),

              const SizedBox(height: 16),

              Text(
                'Historial (${past.length})',
                style: GoogleFonts.nunito(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                  color: AltiroColors.ink,
                ),
              ),
              const SizedBox(height: 8),

              if (past.isEmpty)
                const _EmptyOrdersBox(
                  message: 'Todavía no hay pedidos finalizados.',
                )
              else
                for (final order in past)
                  _OrderSummaryCard(
                    order: order,
                    onTap: () => onSelectOrder(order.id),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _OrderSummaryCard extends StatelessWidget {
  const _OrderSummaryCard({
    required this.order,
    required this.onTap,
  });

  final AltiroOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusVariant = switch (order.status) {
      OrderStatus.delivered => AltiroPillVariant.green,
      OrderStatus.cancelled => AltiroPillVariant.red,
      _ => AltiroPillVariant.amber,
    };

    final payVariant = switch (order.paymentStatus) {
      PaymentStatus.confirmed => AltiroPillVariant.green,
      PaymentStatus.rejected => AltiroPillVariant.red,
      _ => AltiroPillVariant.amber,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AltiroRadii.notice),
        border: Border.all(color: AltiroColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                order.id,
                style: GoogleFonts.nunito(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: AltiroColors.ink,
                ),
              ),
              AltiroPill(label: order.status.label, variant: statusVariant),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${order.restaurantEmoji} ${order.restaurantName} · ${order.partySize} persona${order.partySize == 1 ? '' : 's'}',
            style: GoogleFonts.nunito(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AltiroColors.ink,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${order.formattedReservationDate} · llegada ${order.arrivalTime} · ${order.modality == ReservationModality.pickup ? 'Retiro' : 'Presencial'}',
            style: GoogleFonts.nunito(
              fontSize: 12,
              color: AltiroColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 7),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AltiroPill(
                label: order.paymentStatus == PaymentStatus.confirmed
                    ? '✓ Pago confirmado'
                    : order.paymentStatus.label,
                variant: payVariant,
              ),
              Text(
                formatClp(order.totalClp),
                style: GoogleFonts.nunito(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: AltiroColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          SizedBox(
            width: double.infinity,
            child: order.isActive
                ? ElevatedButton(
                    key: Key('open-order-${order.id}'),
                    onPressed: onTap,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      textStyle: GoogleFonts.nunito(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    child: const Text('Ver detalle y seguimiento'),
                  )
                : OutlinedButton(
                    key: Key('open-order-${order.id}'),
                    onPressed: onTap,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      textStyle: GoogleFonts.nunito(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    child: const Text('Ver detalle y seguimiento'),
                  ),
          ),
        ],
      ),
    );
  }
}

class _EmptyOrdersBox extends StatelessWidget {
  const _EmptyOrdersBox({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
      alignment: Alignment.center,
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: GoogleFonts.nunito(
          fontSize: 13.5,
          color: AltiroColors.muted,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
