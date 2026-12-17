import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../theme/kds_theme.dart';
import '../../domain/kds_models.dart';

/// Tarjeta operacional de comanda fiel a Figura D3 y `.ticket` del HTML V5.2.
/// Muestra solo información operacional de cocina (sin precios ni contacto del cliente).
class KdsTicketCard extends StatelessWidget {
  const KdsTicketCard({
    super.key,
    required this.ticket,
    required this.disabled,
    required this.onAdvanceStatus,
  });

  final KdsTicket ticket;
  final bool disabled;
  final VoidCallback onAdvanceStatus;

  @override
  Widget build(BuildContext context) {
    final (Color badgeBg, Color badgeFg) = switch (ticket.status) {
      KdsTicketStatus.confirmed => (
          KdsColors.pillGrayBg,
          KdsColors.pillGrayText,
        ),
      KdsTicketStatus.preparing => (
          KdsColors.softGreen,
          KdsColors.primaryDark,
        ),
      KdsTicketStatus.ready => (
          KdsColors.pillAmberBg,
          KdsColors.pillAmberText,
        ),
      KdsTicketStatus.delivered => (
          KdsColors.softGreen,
          KdsColors.primaryDark,
        ),
    };

    final Color actionColor = switch (ticket.status) {
      KdsTicketStatus.confirmed => KdsColors.charcoal,
      KdsTicketStatus.preparing => KdsColors.primary,
      KdsTicketStatus.ready => KdsColors.primaryDark,
      KdsTicketStatus.delivered => KdsColors.primaryDark,
    };

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KdsColors.line, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D183525),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Cabecera de comanda (#ALT-XXXX + pill de estado)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              color: KdsColors.ticketHeaderBg,
              border: Border(bottom: BorderSide(color: KdsColors.line)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    ticket.orderCode,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.nunito(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: KdsColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      ticket.status.badgeLabel,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.nunito(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: badgeFg,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Cuerpo: llegada, inicio objetivo, modalidad y desglose por persona
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Llegada ${ticket.arrivalTime}',
                      style: GoogleFonts.nunito(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: KdsColors.primaryDark,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        ticket.modalityLabel,
                        textAlign: TextAlign.end,
                        style: GoogleFonts.nunito(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: KdsColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'Inicio objetivo ${ticket.startTargetTime}',
                  style: GoogleFonts.nunito(
                    fontSize: 12.2,
                    fontWeight: FontWeight.w800,
                    color: KdsColors.muted,
                  ),
                ),
                const SizedBox(height: 10),

                // Desglose por persona
                for (var i = 0; i < ticket.guestNames.length; i++)
                  _GuestItemsBox(
                    guestName: ticket.guestNames[i],
                    items: ticket.items
                        .where((item) => item.personIndex == i)
                        .toList(),
                  ),
              ],
            ),
          ),

          // Pie con botón táctil grande de transición
          if (ticket.status.nextStatus != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: KdsColors.line)),
              ),
              child: ElevatedButton(
                key: Key('kds-action-${ticket.docId}'),
                onPressed: disabled ? null : onAdvanceStatus,
                style: ElevatedButton.styleFrom(
                  backgroundColor: actionColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  textStyle: GoogleFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                child: Text(ticket.status.nextActionLabel),
              ),
            ),
        ],
      ),
    );
  }
}

class _GuestItemsBox extends StatelessWidget {
  const _GuestItemsBox({
    required this.guestName,
    required this.items,
  });

  final String guestName;
  final List<KdsTicketItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: KdsColors.guestBoxBg,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: KdsColors.guestBoxBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            guestName,
            style: GoogleFonts.nunito(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: KdsColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          if (items.isEmpty)
            Text(
              'Sin platos asignados',
              style: GoogleFonts.nunito(
                fontSize: 12.2,
                color: KdsColors.muted,
              ),
            )
          else
            for (final item in items) ...[
              Text(
                '${item.quantity} × ${item.name}',
                style: GoogleFonts.nunito(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: KdsColors.ink,
                ),
              ),
              if (item.note.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 1, bottom: 3),
                  child: Text(
                    item.note.trim(),
                    style: GoogleFonts.nunito(
                      fontSize: 12.6,
                      fontWeight: FontWeight.w900,
                      color: KdsColors.accentCoral,
                    ),
                  ),
                ),
            ],
        ],
      ),
    );
  }
}
