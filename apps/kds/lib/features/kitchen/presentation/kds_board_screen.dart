import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/kds_theme.dart';
import '../domain/kds_models.dart';
import '../domain/kds_repository.dart';
import 'widgets/kds_ticket_card.dart';

/// Pantalla operacional principal de altiro KDS (Guía V2.0 secc. 12 y Figura D3).
/// Sin ventas, sin Premium, sin mapas ni controles de simulación.
class KdsBoardScreen extends StatefulWidget {
  const KdsBoardScreen({
    super.key,
    required this.repository,
    required this.onSignOut,
    this.userEmail = '',
  });

  final KdsRepository repository;
  final Future<void> Function() onSignOut;
  final String userEmail;

  @override
  State<KdsBoardScreen> createState() => _KdsBoardScreenState();
}

class _KdsBoardScreenState extends State<KdsBoardScreen> {
  final Set<String> _busyTicketIds = {};
  bool _linkingStaging = false;

  Future<void> _handleAdvance(KdsTicket ticket) async {
    if (_busyTicketIds.contains(ticket.docId)) return;
    setState(() => _busyTicketIds.add(ticket.docId));
    try {
      await widget.repository.advanceTicketStatus(ticket);
      if (!mounted) return;
      final nextLabel = ticket.status.nextStatus?.badgeLabel ?? '';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '${ticket.orderCode} → $nextLabel',
              style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
            ),
            backgroundColor: KdsColors.charcoal,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo actualizar ${ticket.orderCode}: $e'),
          backgroundColor: KdsColors.accentCoral,
        ),
      );
    } finally {
      if (mounted) setState(() => _busyTicketIds.remove(ticket.docId));
    }
  }

  String _formatSyncTime(DateTime? dt) {
    if (dt == null) return '—';
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final repo = widget.repository;
        final selected = repo.selectedRestaurant;
        final tickets = repo.activeTickets;

        return Scaffold(
          backgroundColor: KdsColors.background,
          body: SafeArea(
            child: Column(
              children: [
                // Cabecera operativa oscura (#1F4D30)
                Container(
                  width: double.infinity,
                  color: KdsColors.headerDark,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      // Izquierda: logo + nombre local + subtítulo
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/images/altiro_logo.png',
                            width: 36,
                            height: 36,
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                selected != null
                                    ? 'Comandas · ${selected.name}'
                                    : 'altiro KDS',
                                style: GoogleFonts.nunito(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  height: 1.1,
                                ),
                              ),
                              Text(
                                'PANTALLA OPERATIVA DE COCINA · KDS',
                                style: GoogleFonts.nunito(
                                  fontSize: 10.8,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.1,
                                  color: KdsColors.headerSubtle,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // Derecha: estado conexión, contador, Actualizar y Cerrar sesión
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (repo.authorizedRestaurants.length > 1 &&
                              selected != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: selected.id,
                                  isDense: true,
                                  items: repo.authorizedRestaurants
                                      .map(
                                        (r) => DropdownMenuItem<String>(
                                          value: r.id,
                                          child: Text(
                                            '${r.emoji} ${r.name}',
                                            style: GoogleFonts.nunito(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (id) {
                                    if (id != null) repo.selectRestaurant(id);
                                  },
                                ),
                              ),
                            ),

                          _ConnectionBadge(state: repo.connectionState),

                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: KdsColors.softGreen,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '${tickets.length} pendiente${tickets.length == 1 ? '' : 's'}',
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: KdsColors.primaryDark,
                              ),
                            ),
                          ),

                          if (repo.lastSyncedAt != null)
                            Text(
                              'Sync ${_formatSyncTime(repo.lastSyncedAt)}',
                              style: GoogleFonts.nunito(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: KdsColors.headerSubtle,
                              ),
                            ),

                          ElevatedButton.icon(
                            key: const Key('kds-refresh-btn'),
                            onPressed: (selected == null || repo.isRefreshing)
                                ? null
                                : () => repo.refreshFromServer(),
                            icon: repo.isRefreshing
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.refresh_rounded, size: 17),
                            label: Text(
                              repo.isRefreshing
                                  ? 'Actualizando...'
                                  : 'Actualizar',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: KdsColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                            ),
                          ),

                          OutlinedButton(
                            key: const Key('kds-signout-btn'),
                            onPressed: () => widget.onSignOut(),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              side: const BorderSide(
                                color: Color(0x66FFFFFF),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                            ),
                            child: const Text('Cerrar sesión'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Banner de aviso/error si hay desconexión o error de lectura
                if (repo.errorMessage != null)
                  Container(
                    width: double.infinity,
                    color: KdsColors.pillAmberBg,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: KdsColors.pillAmberText,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            repo.errorMessage!,
                            style: GoogleFonts.nunito(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: KdsColors.pillAmberText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Cuerpo principal
                Expanded(
                  child: _buildBody(repo, selected, tickets),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(
    KdsRepository repo,
    KdsRestaurantOption? selected,
    List<KdsTicket> tickets,
  ) {
    if (repo.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (selected == null) {
      return _buildNoMembershipStagingView(repo);
    }

    if (tickets.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🍽️', style: TextStyle(fontSize: 44)),
              const SizedBox(height: 10),
              Text(
                'No hay comandas pagadas pendientes',
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: KdsColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Los pedidos confirmados de ${selected.name} aparecerán aquí automáticamente.',
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  color: KdsColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1360
            ? 4
            : width >= 980
                ? 3
                : width >= 620
                    ? 2
                    : 1;
        const spacing = 14.0;
        final cardWidth =
            (width - 36 - spacing * (columns - 1)) / columns;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final ticket in tickets)
                SizedBox(
                  width: cardWidth,
                  child: KdsTicketCard(
                    key: ValueKey('ticket-${ticket.docId}'),
                    ticket: ticket,
                    disabled: _busyTicketIds.contains(ticket.docId) ||
                        repo.connectionState == KdsConnectionState.offline,
                    onAdvanceStatus: () => _handleAdvance(ticket),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNoMembershipStagingView(KdsRepository repo) {
    final options = repo.allRestaurantsForStagingLink;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: KdsColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Sin local asignado aún',
                  style: GoogleFonts.nunito(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: KdsColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tu cuenta (${widget.userEmail}) aún no tiene membresía de cocina en altiro-staging. Selecciona un restaurante para vincular tu rol kitchen y comenzar a recibir comandas:',
                  style: GoogleFonts.nunito(
                    fontSize: 13.5,
                    color: KdsColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                if (options.isEmpty)
                  Text(
                    'No hay restaurantes cargados todavía. Abre primero la app cliente altiro para ejecutar el seed inicial en Firestore.',
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      color: KdsColors.pillRedText,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else
                  for (final r in options)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: KdsColors.guestBoxBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: KdsColors.guestBoxBorder),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${r.emoji} ${r.name}',
                              style: GoogleFonts.nunito(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w900,
                                color: KdsColors.ink,
                              ),
                            ),
                          ),
                          ElevatedButton(
                            onPressed: _linkingStaging
                                ? null
                                : () async {
                                    setState(() => _linkingStaging = true);
                                    try {
                                      await repo.linkKitchenRoleInStaging(r.id);
                                    } finally {
                                      if (mounted) {
                                        setState(() => _linkingStaging = false);
                                      }
                                    }
                                  },
                            child: const Text('Vincular cocina'),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConnectionBadge extends StatelessWidget {
  const _ConnectionBadge({required this.state});

  final KdsConnectionState state;

  @override
  Widget build(BuildContext context) {
    final (String label, Color dot, Color bg, Color fg) = switch (state) {
      KdsConnectionState.live => (
          'EN SERVICIO',
          const Color(0xFF4BE076),
          const Color(0xFF2D6A43),
          Colors.white,
        ),
      KdsConnectionState.cached => (
          'CACHÉ LOCAL',
          const Color(0xFFFFC857),
          const Color(0xFF4C4321),
          Colors.white,
        ),
      KdsConnectionState.offline => (
          'SIN CONEXIÓN',
          KdsColors.accentCoral,
          const Color(0xFF5C261F),
          Colors.white,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
