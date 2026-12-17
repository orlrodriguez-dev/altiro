import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/clp_formatter.dart';
import '../../../../theme/partners_theme.dart';
import '../../domain/partners_models.dart';
import '../../domain/partners_repository.dart';

/// Módulo Carta e Inventario (alta/edición de platos en CLP, stock y pausa de pedidos).
class PartnersMenuSection extends StatefulWidget {
  const PartnersMenuSection({
    super.key,
    required this.restaurant,
    required this.repository,
  });

  final PartnerRestaurant restaurant;
  final PartnersRepository repository;

  @override
  State<PartnersMenuSection> createState() => _PartnersMenuSectionState();
}

class _PartnersMenuSectionState extends State<PartnersMenuSection> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _categoryCtrl = TextEditingController(text: 'Almuerzos');
  final _priceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController(text: '20');
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _categoryCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  Future<void> _addProduct() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      await widget.repository.addProduct(
        name: _nameCtrl.text,
        category: _categoryCtrl.text,
        priceClp: int.parse(_priceCtrl.text.trim()),
        stock: int.tryParse(_stockCtrl.text.trim()) ?? 20,
      );
      _nameCtrl.clear();
      _priceCtrl.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Producto agregado a la carta.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.restaurant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Carta e inventario',
          style: GoogleFonts.nunito(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: PartnersColors.ink,
          ),
        ),
        Text(
          'Los cambios en precios CLP, stock y disponibilidad se reflejan en tiempo real en altiro.',
          style: GoogleFonts.nunito(
            fontSize: 13.2,
            color: PartnersColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 14),

        // Switch de pausa de pedidos
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: r.available
                ? PartnersColors.noticeBg
                : PartnersColors.pillRedBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: r.available,
              onChanged: (v) => widget.repository.toggleReceiving(v),
              title: Text(
                r.available
                    ? 'Recepción de pedidos activa'
                    : 'Nuevos pedidos pausados para este local',
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  color: r.available
                      ? PartnersColors.primaryDark
                      : PartnersColors.pillRedText,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Lista de productos actuales
        Container(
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
              Text(
                'Productos publicados (${r.products.length})',
                style: GoogleFonts.nunito(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              if (r.products.isEmpty)
                Text(
                  'Aún no has agregado productos a tu carta.',
                  style: GoogleFonts.nunito(
                    color: PartnersColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                )
              else
                for (final p in r.products)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: PartnersColors.line),
                      ),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${p.emoji} ${p.name}',
                              style: GoogleFonts.nunito(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              '${p.category} · ${formatClp(p.priceClp)} · Stock: ${p.stock}',
                              style: GoogleFonts.nunito(
                                fontSize: 12.5,
                                color: PartnersColors.muted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            OutlinedButton(
                              onPressed: () => widget.repository.updateProduct(
                                p.copyWith(stock: (p.stock + 5)),
                              ),
                              child: const Text('+5 stock'),
                            ),
                            const SizedBox(width: 6),
                            OutlinedButton(
                              onPressed: () =>
                                  widget.repository.deleteProduct(p.id),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: PartnersColors.accentCoral,
                              ),
                              child: const Text('Quitar'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Formulario agregar producto
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: PartnersColors.line),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Agregar producto',
                  style: GoogleFonts.nunito(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  key: const Key('partners-new-prod-name'),
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del plato',
                    hintText: 'Ej.: Menú ejecutivo',
                  ),
                  validator: (v) =>
                      (v ?? '').trim().length < 2 ? 'Ingresa el nombre.' : null,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('partners-new-prod-cat'),
                        controller: _categoryCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Categoría',
                        ),
                        validator: (v) => (v ?? '').trim().isEmpty
                            ? 'Ingresa categoría.'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        key: const Key('partners-new-prod-price'),
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Precio CLP',
                          hintText: '7490',
                        ),
                        validator: (v) {
                          final n = int.tryParse((v ?? '').trim());
                          if (n == null || n <= 0) return 'Monto inválido';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 90,
                      child: TextFormField(
                        controller: _stockCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Stock'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  key: const Key('partners-add-prod-btn'),
                  onPressed: _saving ? null : _addProduct,
                  child: Text(
                    _saving ? 'Guardando...' : '+ Agregar producto',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Módulo Capacidad y Mesas (operación mixta: cupo protegido altiro + carga convencional).
class PartnersCapacitySection extends StatefulWidget {
  const PartnersCapacitySection({
    super.key,
    required this.restaurant,
    required this.repository,
  });

  final PartnerRestaurant restaurant;
  final PartnersRepository repository;

  @override
  State<PartnersCapacitySection> createState() =>
      _PartnersCapacitySectionState();
}

class _PartnersCapacitySectionState extends State<PartnersCapacitySection> {
  late int _totalTables;
  late int _altiroQuota;
  late int _conventionalLoad;
  late int _toleranceMin;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _syncFromRestaurant();
  }

  @override
  void didUpdateWidget(covariant PartnersCapacitySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.restaurant.id != widget.restaurant.id) {
      _syncFromRestaurant();
    }
  }

  void _syncFromRestaurant() {
    _totalTables = widget.restaurant.totalTables;
    _altiroQuota = widget.restaurant.altiroQuota;
    _conventionalLoad = widget.restaurant.conventionalLoad;
    _toleranceMin = widget.restaurant.toleranceMin.clamp(15, 20);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.repository.updateCapacity(
        totalTables: _totalTables,
        altiroQuota: _altiroQuota,
        conventionalLoad: _conventionalLoad,
        toleranceMin: _toleranceMin,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Capacidad mixta actualizada.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Capacidad y mesas (operación mixta)',
          style: GoogleFonts.nunito(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: PartnersColors.ink,
          ),
        ),
        Text(
          'Define cuántas mesas proteges para altiro sin desplazar tu servicio presencial convencional.',
          style: GoogleFonts.nunito(
            fontSize: 13.2,
            color: PartnersColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: PartnersColors.line),
          ),
          child: Column(
            children: [
              _StepperRow(
                label: 'Mesas totales del salón',
                value: _totalTables,
                min: 1,
                max: 60,
                onChanged: (v) => setState(() {
                  _totalTables = v;
                  if (_altiroQuota > _totalTables) _altiroQuota = _totalTables;
                  if (_conventionalLoad > _totalTables) {
                    _conventionalLoad = _totalTables;
                  }
                }),
              ),
              const Divider(),
              _StepperRow(
                label: 'Cupo protegido para altiro',
                value: _altiroQuota,
                min: 0,
                max: _totalTables,
                onChanged: (v) => setState(() => _altiroQuota = v),
              ),
              const Divider(),
              _StepperRow(
                label: 'Mesas ocupadas por clientes convencionales',
                value: _conventionalLoad,
                min: 0,
                max: _totalTables,
                onChanged: (v) => setState(() => _conventionalLoad = v),
              ),
              const Divider(),
              _StepperRow(
                label: 'Tolerancia de atraso (minutos, 15–20)',
                value: _toleranceMin,
                min: 15,
                max: 20,
                onChanged: (v) => setState(() => _toleranceMin = v),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: const Key('partners-save-capacity'),
                  onPressed: _saving ? null : _save,
                  child: Text(
                    _saving ? 'Guardando...' : 'Guardar configuración de capacidad',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 13.8,
                fontWeight: FontWeight.w800,
                color: PartnersColors.ink,
              ),
            ),
          ),
          OutlinedButton(
            onPressed: value > min ? () => onChanged(value - 1) : null,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(36, 36),
              padding: EdgeInsets.zero,
            ),
            child: const Text('−'),
          ),
          SizedBox(
            width: 44,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: PartnersColors.primaryDark,
              ),
            ),
          ),
          OutlinedButton(
            onPressed: value < max ? () => onChanged(value + 1) : null,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(36, 36),
              padding: EdgeInsets.zero,
            ),
            child: const Text('+'),
          ),
        ],
      ),
    );
  }
}
