import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/text_normalizer.dart';
import '../../../core/widgets/altiro_notice.dart';
import '../../../core/widgets/altiro_pill.dart';
import '../../../theme/altiro_tokens.dart';
import '../../orders/domain/order_models.dart';

/// Pantalla de confirmación inmediata tras crear la reserva/pedido.
class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({
    super.key,
    required this.order,
    required this.onGoToTracking,
    required this.onBackToHome,
  });

  final AltiroOrder order;
  final VoidCallback onGoToTracking;
  final VoidCallback onBackToHome;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AltiroSpacing.content),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AltiroRadii.cardLg),
              border: Border.all(color: AltiroColors.line),
            ),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: AltiroColors.soft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: AltiroColors.primary,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '¡Reserva confirmada!',
                  style: GoogleFonts.nunito(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: AltiroColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pedido ${order.id} en ${order.restaurantName}',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AltiroColors.muted,
                  ),
                ),
                const SizedBox(height: 10),
                const AltiroPill(
                  label: '✓ Pago confirmado',
                  variant: AltiroPillVariant.green,
                ),
                const Divider(height: 24, color: AltiroColors.line),
                _SummaryRow(
                  label: 'Fecha y llegada',
                  value:
                      '${order.formattedReservationDate} · ${order.arrivalTime}',
                ),
                const SizedBox(height: 6),
                _SummaryRow(
                  label: 'Modalidad',
                  value: order.modality == ReservationModality.pickup
                      ? 'Retiro en local'
                      : 'Presencial (${order.partySize} persona${order.partySize == 1 ? '' : 's'})',
                ),
                const SizedBox(height: 6),
                _SummaryRow(
                  label: 'Total pagado',
                  value: formatClp(order.totalClp),
                  highlight: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const AltiroNotice(
            child: Text(
              'Tu pedido ya está visible en Mis pedidos. La cocina lo preparará para coincidir con tu hora de llegada.',
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              key: const Key('confirmation-track-btn'),
              onPressed: onGoToTracking,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Text('Ver seguimiento en Mis pedidos'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onBackToHome,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Text('Volver al inicio'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.nunito(
            fontSize: 13,
            color: AltiroColors.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: GoogleFonts.nunito(
              fontSize: highlight ? 15 : 13.2,
              color: highlight ? AltiroColors.primaryDark : AltiroColors.ink,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}
