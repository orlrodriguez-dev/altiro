import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/altiro_toast.dart';
import '../../../core/utils/text_normalizer.dart';
import '../../../core/widgets/altiro_notice.dart';
import '../../../theme/altiro_tokens.dart';
import '../../orders/domain/order_models.dart';
import '../../orders/domain/orders_repository.dart';
import '../../restaurant_menu/presentation/restaurant_menu_screen.dart';

/// Pantalla de Checkout / Reserva con fecha, hora, comensales, acompañantes y validaciones.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({
    super.key,
    required this.payload,
    required this.ordersRepository,
    required this.authorName,
    required this.onBackToMenu,
    required this.onOrderConfirmed,
  });

  final MenuCheckoutPayload payload;
  final OrdersRepository ordersRepository;
  final String authorName;
  final VoidCallback onBackToMenu;
  final ValueChanged<AltiroOrder> onOrderConfirmed;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();

  late ReservationModality _modality;
  late DateTime _reservationDate;
  late TextEditingController _arrivalController;
  late int _partySize;
  late List<TextEditingController> _guestControllers;
  bool _acceptedTerms = false;
  bool _submitting = false;

  static final RegExp _timePattern = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

  @override
  void initState() {
    super.initState();
    _modality = ReservationModality.dineIn;
    final now = DateTime.now();
    _reservationDate = DateTime(now.year, now.month, now.day);

    // Hora inicial sugerida: +30 min redondeada a bloques de 15 min
    final suggested = now.add(const Duration(minutes: 30));
    final roundedMin = ((suggested.minute + 14) ~/ 15) * 15;
    final initialTime = DateTime(
      suggested.year,
      suggested.month,
      suggested.day,
      suggested.hour,
    ).add(Duration(minutes: roundedMin));
    final hh = initialTime.hour.toString().padLeft(2, '0');
    final mm = initialTime.minute.toString().padLeft(2, '0');
    _arrivalController = TextEditingController(text: '$hh:$mm');

    _partySize = widget.payload.partySize;
    _guestControllers = List.generate(
      _partySize,
      (i) => TextEditingController(
        text: i < widget.payload.guestNames.length
            ? widget.payload.guestNames[i]
            : 'Persona ${i + 1}',
      ),
    );
  }

  @override
  void dispose() {
    _arrivalController.dispose();
    for (final c in _guestControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _changePartySize(int nextSize) {
    final minParty = widget.payload.items.fold<int>(
      1,
      (maxP, item) => item.personIndex + 1 > maxP ? item.personIndex + 1 : maxP,
    );
    final clamped = nextSize.clamp(minParty, 8);
    if (nextSize < minParty) {
      showAltiroToast(
        context,
        'Hay platos asignados hasta el Comensal $minParty.',
      );
    }
    setState(() {
      _partySize = clamped;
      while (_guestControllers.length < _partySize) {
        _guestControllers.add(
          TextEditingController(
            text: 'Persona ${_guestControllers.length + 1}',
          ),
        );
      }
      while (_guestControllers.length > _partySize) {
        _guestControllers.removeLast().dispose();
      }
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _reservationDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => _reservationDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final parts = _arrivalController.text.split(':');
    final initial = parts.length == 2
        ? TimeOfDay(
            hour: int.tryParse(parts[0]) ?? 13,
            minute: int.tryParse(parts[1]) ?? 15,
          )
        : const TimeOfDay(hour: 13, minute: 15);
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked != null) {
      final hh = picked.hour.toString().padLeft(2, '0');
      final mm = picked.minute.toString().padLeft(2, '0');
      setState(() => _arrivalController.text = '$hh:$mm');
    }
  }

  String _formatDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  int get _subtotalClp =>
      widget.payload.items.fold<int>(0, (sum, x) => sum + x.lineTotalClp);

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      showAltiroToast(context, 'Revisa los campos marcados antes de confirmar.');
      return;
    }
    if (!_acceptedTerms) {
      showAltiroToast(
        context,
        'Debes aceptar las condiciones de reserva y cancelación.',
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final names = List<String>.generate(_partySize, (i) {
        final raw = _guestControllers[i].text.trim();
        return raw.isEmpty ? 'Persona ${i + 1}' : raw;
      });
      final draft = CreateOrderDraft(
        restaurantId: widget.payload.restaurant.id,
        restaurantName: widget.payload.restaurant.name,
        restaurantEmoji: widget.payload.restaurant.emoji,
        reservationDate: _reservationDate,
        arrivalTime: _arrivalController.text.trim(),
        modality: _modality,
        partySize: _partySize,
        guestNames: names,
        items: widget.payload.items,
        authorName: widget.authorName,
      );
      final order = await widget.ordersRepository.createOrder(draft);
      if (!mounted) return;
      widget.onOrderConfirmed(order);
    } catch (e) {
      if (!mounted) return;
      showAltiroToast(
        context,
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.payload.restaurant;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AltiroSpacing.content),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OutlinedButton(
              onPressed: widget.onBackToMenu,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
              child: const Text('← Volver al menú'),
            ),
            const SizedBox(height: 12),

            Text(
              'Confirma tu reserva',
              style: GoogleFonts.nunito(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: AltiroColors.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${r.name} · ${_modality == ReservationModality.pickup ? 'Retiro en local' : 'Mesa para $_partySize persona${_partySize == 1 ? '' : 's'}'}',
              style: GoogleFonts.nunito(
                fontSize: 12.6,
                color: AltiroColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),

            // Modalidad
            Text(
              'Modalidad',
              style: GoogleFonts.nunito(
                fontSize: 12.6,
                fontWeight: FontWeight.w900,
                color: AltiroColors.ink,
              ),
            ),
            const SizedBox(height: 5),
            DropdownButtonFormField<ReservationModality>(
              key: const Key('checkout-modality'),
              initialValue: _modality,
              decoration: const InputDecoration(),
              items: ReservationModality.values
                  .map(
                    (m) => DropdownMenuItem<ReservationModality>(
                      value: m,
                      child: Text(
                        m.label,
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _modality = v);
              },
            ),
            const SizedBox(height: 12),

            // Caja destacada fecha y hora (igual al bloque verde de V5.2)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F9F3),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AltiroColors.primary, width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '🕒 Fecha y hora de llegada al restaurante',
                    style: GoogleFonts.nunito(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      color: AltiroColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Fecha',
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: AltiroColors.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            OutlinedButton.icon(
                              key: const Key('checkout-date-btn'),
                              onPressed: _pickDate,
                              icon: const Icon(Icons.calendar_today, size: 15),
                              label: Text(_formatDate(_reservationDate)),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hora (HH:MM)',
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: AltiroColors.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            TextFormField(
                              key: const Key('checkout-arrival-input'),
                              controller: _arrivalController,
                              keyboardType: TextInputType.datetime,
                              style: GoogleFonts.nunito(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: AltiroColors.ink,
                              ),
                              decoration: InputDecoration(
                                hintText: '13:15',
                                suffixIcon: IconButton(
                                  tooltip: 'Elegir hora',
                                  icon: const Icon(Icons.schedule, size: 18),
                                  onPressed: _pickTime,
                                ),
                              ),
                              validator: (value) {
                                final v = (value ?? '').trim();
                                if (!_timePattern.hasMatch(v)) {
                                  return 'Usa formato HH:MM';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Esta será la hora visible en tu pedido, altiro Partners y la comanda de cocina (KDS).',
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      color: AltiroColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Cantidad de comensales y nombres de acompañantes
            Text(
              'Comensales y acompañantes',
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: AltiroColors.primaryDark,
              ),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<int>(
              key: const Key('checkout-party-dropdown'),
              initialValue: _partySize,
              decoration: const InputDecoration(),
              items: List.generate(
                8,
                (i) => DropdownMenuItem<int>(
                  value: i + 1,
                  child: Text(
                    '${i + 1} persona${i == 0 ? '' : 's'}',
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ),
              onChanged: (v) {
                if (v != null) _changePartySize(v);
              },
            ),
            const SizedBox(height: 8),

            for (var i = 0; i < _partySize; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      i == 0 ? 'Comensal 1 (titular)' : 'Acompañante ${i + 1}',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: AltiroColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextFormField(
                      key: Key('checkout-guest-$i'),
                      controller: _guestControllers[i],
                      onChanged: (_) => setState(() {}),
                      style: GoogleFonts.nunito(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Nombre o apodo (ej.: Persona ${i + 1})',
                      ),
                      validator: (val) {
                        final trimmed = (val ?? '').trim();
                        if (trimmed.isEmpty) {
                          return 'Ingresa un nombre o etiqueta';
                        }
                        if (trimmed.length < 2) {
                          return 'Mínimo 2 caracteres';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 6),

            // Resumen de platos por comensal (.groups-card)
            Text(
              'Resumen por persona',
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: AltiroColors.primaryDark,
              ),
            ),
            const SizedBox(height: 4),
            for (var i = 0; i < _partySize; i++) _buildGuestSummaryCard(i),

            const Divider(height: 24, color: AltiroColors.line),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total a pagar',
                  style: GoogleFonts.nunito(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    color: AltiroColors.ink,
                  ),
                ),
                Text(
                  formatClp(_subtotalClp),
                  style: GoogleFonts.nunito(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AltiroColors.primaryDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Aviso de política de servicio (reglas de negocio V2.0)
            AltiroNotice(
              child: Text(
                '${_formatDate(_reservationDate)} · ${_modality.label} · Cancelación gratuita hasta 15 min antes de llegar y sin inicio de preparación. Aviso al superar ${r.toleranceMin} min; cierre desde +20 min por inasistencia tras contacto, conforme a condiciones y derechos del consumidor.',
                style: GoogleFonts.nunito(
                  fontSize: 12.2,
                  color: AltiroColors.noticeText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            InkWell(
              onTap: () => setState(() => _acceptedTerms = !_acceptedTerms),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Checkbox(
                      key: const Key('checkout-terms-checkbox'),
                      value: _acceptedTerms,
                      onChanged: (v) =>
                          setState(() => _acceptedTerms = v ?? false),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Acepto las condiciones de reserva y cancelación',
                        style: GoogleFonts.nunito(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AltiroColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                key: const Key('checkout-confirm-btn'),
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                child: Text(
                  _submitting
                      ? 'Confirmando reserva...'
                      : 'Confirmar reserva y pedido',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuestSummaryCard(int index) {
    final name = _guestControllers[index].text.trim().isEmpty
        ? 'Persona ${index + 1}'
        : _guestControllers[index].text.trim();
    final guestItems =
        widget.payload.items.where((x) => x.personIndex == index).toList();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 4),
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
            '👤 $name',
            style: GoogleFonts.nunito(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: AltiroColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          if (guestItems.isEmpty)
            Text(
              'Sin platos asignados',
              style: GoogleFonts.nunito(
                fontSize: 12,
                color: AltiroColors.muted,
              ),
            )
          else
            for (final item in guestItems)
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
