import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/clp_formatter.dart';
import '../../../../theme/partners_theme.dart';
import '../../domain/partners_models.dart';
import '../../domain/partners_repository.dart';

/// Módulo Resumen / Analítica básica fiel a Figura D2 y Guía V2.0.
class PartnersSummarySection extends StatelessWidget {
  const PartnersSummarySection({
    super.key,
    required this.restaurant,
    required this.orders,
    required this.repository,
    required this.onGoToOrders,
  });

  final PartnerRestaurant restaurant;
  final List<PartnerOrder> orders;
  final PartnersRepository repository;
  final VoidCallback onGoToOrders;

  @override
  Widget build(BuildContext context) {
    final activeOrders = orders.where((o) => o.isActive).toList();
    final deliveredOrders = orders.where((o) => o.isDelivered).toList();
    final netSales = deliveredOrders.fold<int>(0, (s, o) => s + o.totalClp);
    final commission6 = (netSales * 0.06).round();
    final pspRef = (netSales * 0.025).round();
    final expectedNet = (netSales - commission6 - pspRef).clamp(0, netSales);
    final usedTables =
        (restaurant.conventionalLoad + activeOrders.where((o) => !o.isPickup).length)
            .clamp(0, restaurant.totalTables);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Encabezado + control de pausa rápido
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Panel de restaurante',
                  style: GoogleFonts.nunito(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: PartnersColors.ink,
                  ),
                ),
                Text(
                  '${restaurant.emoji} ${restaurant.name} · ${restaurant.type}',
                  style: GoogleFonts.nunito(
                    fontSize: 13.5,
                    color: PartnersColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StatusBadge(
                  label: restaurant.available ? '● Disponible' : '● Pausado',
                  green: restaurant.available,
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  key: const Key('partners-toggle-receiving'),
                  onPressed: () =>
                      repository.toggleReceiving(!restaurant.available),
                  child: Text(
                    restaurant.available
                        ? 'Pausar pedidos'
                        : 'Reanudar pedidos',
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Tarjetas KPI (.metrics)
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 620 ? 3 : 2;
            const gap = 10.0;
            final cardW = (constraints.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                SizedBox(
                  width: cardW,
                  child: _MetricCard(
                    label: 'PEDIDOS ACTIVOS',
                    value: '${activeOrders.length}',
                    subtitle: '${orders.length} totales registrados',
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: _MetricCard(
                    label: 'VENTAS ENTREGADAS',
                    value: formatClp(netSales),
                    subtitle: 'Neto esperado: ${formatClp(expectedNet)}',
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: _MetricCard(
                    label: 'OCUPACIÓN MIXTA',
                    value: '$usedTables / ${restaurant.totalTables} mesas',
                    subtitle: 'Cupo altiro: ${restaurant.altiroQuota} mesas',
                    valueColor: usedTables >= restaurant.totalTables
                        ? PartnersColors.accentCoral
                        : PartnersColors.primaryDark,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),

        // Conciliación económica separada (Guía V2.0 secc. 10)
        _SectionCard(
          title: 'Resumen financiero altiro (comisión y PSP separados)',
          child: Column(
            children: [
              _FinanceLine('Ventas entregadas', formatClp(netSales)),
              _FinanceLine('Comisión altiro (6% base)', '- ${formatClp(commission6)}'),
              _FinanceLine(
                'Cargo PSP referencial (2,5% a cargo del local)',
                '- ${formatClp(pspRef)}',
              ),
              const Divider(height: 18),
              _FinanceLine(
                'Neto esperado del restaurante',
                formatClp(expectedNet),
                bold: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Pedidos recibidos recientes
        _SectionCard(
          title: 'Pedidos recibidos',
          trailing: TextButton(
            onPressed: onGoToOrders,
            child: const Text('Ver todos →'),
          ),
          child: orders.isEmpty
              ? Text(
                  'Todavía no hay pedidos para ${restaurant.name}.',
                  style: GoogleFonts.nunito(
                    color: PartnersColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                )
              : Column(
                  children: [
                    for (final o in orders.take(6))
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: PartnersColors.line),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                o.orderCode,
                                style: GoogleFonts.nunito(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                o.isPickup
                                    ? 'Retiro'
                                    : '${o.partySize} persona${o.partySize == 1 ? '' : 's'}',
                                style: GoogleFonts.nunito(fontSize: 13),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                o.arrivalTime,
                                style: GoogleFonts.nunito(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            _OrderStatusPill(order: o),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Módulo Reservas y Pedidos en tiempo real (llegada / check-in y entrega).
class PartnersOrdersSection extends StatelessWidget {
  const PartnersOrdersSection({
    super.key,
    required this.orders,
    required this.repository,
  });

  final List<PartnerOrder> orders;
  final PartnersRepository repository;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Reservas y pedidos',
          style: GoogleFonts.nunito(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: PartnersColors.ink,
          ),
        ),
        Text(
          'Registra la llegada del comensal y confirma entregas sincronizadas con altiro KDS.',
          style: GoogleFonts.nunito(
            fontSize: 13.2,
            color: PartnersColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 14),
        if (orders.isEmpty)
          _SectionCard(
            title: 'Sin reservas activas',
            child: Text(
              'Los pedidos confirmados desde la app cliente altiro aparecerán aquí automáticamente.',
              style: GoogleFonts.nunito(
                color: PartnersColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          )
        else
          for (final o in orders)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: PartnersColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Text(
                        '${o.orderCode} · Llegada ${o.arrivalTime}',
                        style: GoogleFonts.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      _OrderStatusPill(order: o),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${o.isPickup ? 'Retiro en local' : 'Presencial · ${o.partySize} comensal(es)'} · ${formatClp(o.totalClp)}',
                    style: GoogleFonts.nunito(
                      fontSize: 12.8,
                      color: PartnersColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    o.itemsSummary,
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      color: PartnersColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (o.arrived)
                        const _StatusBadge(
                          label: '✓ Llegada registrada',
                          green: true,
                        )
                      else if (o.isActive)
                        OutlinedButton(
                          key: Key('checkin-${o.docId}'),
                          onPressed: () => repository.confirmArrival(o.docId),
                          child: const Text('Registrar llegada'),
                        ),
                      if (o.isActive)
                        ElevatedButton(
                          key: Key('deliver-${o.docId}'),
                          onPressed: () =>
                              repository.markOrderDelivered(o.docId),
                          child: const Text('Confirmar entrega'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.subtitle,
    this.valueColor = PartnersColors.primaryDark,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PartnersColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
              color: PartnersColors.muted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: 21,
              fontWeight: FontWeight.w900,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: GoogleFonts.nunito(
              fontSize: 11.8,
              color: PartnersColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PartnersColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.nunito(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    color: PartnersColors.ink,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _FinanceLine extends StatelessWidget {
  const _FinanceLine(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 13.2,
                fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
                color: PartnersColors.ink,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: bold ? 15 : 13.5,
              fontWeight: FontWeight.w900,
              color: bold ? PartnersColors.primaryDark : PartnersColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.green});
  final String label;
  final bool green;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: green ? PartnersColors.softGreen : PartnersColors.pillRedBg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: GoogleFonts.nunito(
          fontSize: 12,
          fontWeight: FontWeight.w900,
          color: green
              ? PartnersColors.primaryDark
              : PartnersColors.pillRedText,
        ),
      ),
    );
  }
}

class _OrderStatusPill extends StatelessWidget {
  const _OrderStatusPill({required this.order});
  final PartnerOrder order;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (order.status) {
      'delivered' => (PartnersColors.softGreen, PartnersColors.primaryDark),
      'cancelled' => (PartnersColors.pillRedBg, PartnersColors.pillRedText),
      _ => (PartnersColors.pillAmberBg, PartnersColors.pillAmberText),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        order.statusLabel,
        style: GoogleFonts.nunito(
          fontSize: 11.5,
          fontWeight: FontWeight.w900,
          color: fg,
        ),
      ),
    );
  }
}
