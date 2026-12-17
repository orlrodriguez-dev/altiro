import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../theme/partners_theme.dart';
import '../../../auth/domain/partners_auth_repository.dart';
import '../../domain/partners_models.dart';
import '../../domain/partners_repository.dart';

/// Módulo Equipo y Cocina (crea cuentas individuales KDS sin cerrar sesión del admin).
class PartnersTeamSection extends StatefulWidget {
  const PartnersTeamSection({
    super.key,
    required this.currentAdminUid,
    required this.members,
    required this.authRepository,
    required this.repository,
  });

  final String currentAdminUid;
  final List<PartnerMember> members;
  final PartnersAuthRepository authRepository;
  final PartnersRepository repository;

  @override
  State<PartnersTeamSection> createState() => _PartnersTeamSectionState();
}

class _PartnersTeamSectionState extends State<PartnersTeamSection> {
  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _creating = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _createKitchenMember() async {
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _creating = true);
    try {
      final newUid = await widget.authRepository.createStaffAuthAccount(
        name: _nameCtrl.text,
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
      await widget.repository.addTeamMember(
        uid: newUid,
        name: _nameCtrl.text,
        email: _emailCtrl.text,
        roles: const ['kitchen'],
      );
      final createdEmail = _emailCtrl.text.trim();
      _nameCtrl.clear();
      _emailCtrl.clear();
      _passwordCtrl.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cuenta de cocina $createdEmail creada y vinculada a altiro KDS.',
          ),
        ),
      );
    } on PartnersAuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'No se pudo crear la cuenta: $e');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Equipo y acceso a altiro KDS',
          style: GoogleFonts.nunito(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: PartnersColors.ink,
          ),
        ),
        Text(
          'Crea cuentas individuales para el personal de cocina sin cerrar tu sesión de administrador.',
          style: GoogleFonts.nunito(
            fontSize: 13.2,
            color: PartnersColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 14),

        // Miembros actuales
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
                'Integrantes del restaurante (${widget.members.length})',
                style: GoogleFonts.nunito(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              for (final m in widget.members)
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
                            m.name,
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '${m.email} · Roles: ${m.roles.join(', ')}',
                            style: GoogleFonts.nunito(
                              fontSize: 12.2,
                              color: PartnersColors.muted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 6,
                        children: [
                          OutlinedButton(
                            onPressed: () =>
                                widget.repository.toggleMemberKitchenRole(
                                  m.uid,
                                  !m.isKitchen,
                                ),
                            child: Text(
                              m.isKitchen ? 'Quitar KDS' : 'Dar acceso KDS',
                            ),
                          ),
                          if (m.uid != widget.currentAdminUid)
                            OutlinedButton(
                              onPressed: () => widget.repository
                                  .toggleMemberActive(m.uid, !m.active),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: m.active
                                    ? PartnersColors.accentCoral
                                    : PartnersColors.primaryDark,
                              ),
                              child: Text(
                                m.active ? 'Revocar acceso' : 'Reactivar',
                              ),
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

        // Formulario crear cuenta individual de cocina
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
                  'Crear cuenta individual de cocina (rol kitchen)',
                  style: GoogleFonts.nunito(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                if (_error != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: PartnersColors.pillRedBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _error!,
                      style: GoogleFonts.nunito(
                        color: PartnersColors.pillRedText,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                TextFormField(
                  key: const Key('partners-staff-name'),
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del trabajador de cocina',
                    hintText: 'Ej.: Chef Ana',
                  ),
                  validator: (v) =>
                      (v ?? '').trim().length < 2 ? 'Ingresa el nombre.' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  key: const Key('partners-staff-email'),
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Correo individual de cocina',
                    hintText: 'cocina@mirestaurante.cl',
                  ),
                  validator: (v) {
                    final email = (v ?? '').trim();
                    if (email.isEmpty || !_emailPattern.hasMatch(email)) {
                      return 'Correo no válido.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  key: const Key('partners-staff-password'),
                  controller: _passwordCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Contraseña inicial (mínimo 6 caracteres)',
                  ),
                  validator: (v) =>
                      (v ?? '').length < 6 ? 'Mínimo 6 caracteres.' : null,
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  key: const Key('partners-create-staff-btn'),
                  onPressed: _creating ? null : _createKitchenMember,
                  child: Text(
                    _creating
                        ? 'Creando cuenta...'
                        : '+ Crear y vincular cuenta de cocina',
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

/// Módulo Reseñas (lectura y respuesta visible en el perfil del cliente altiro).
class PartnersReviewsSection extends StatefulWidget {
  const PartnersReviewsSection({
    super.key,
    required this.restaurant,
    required this.repository,
  });

  final PartnerRestaurant restaurant;
  final PartnersRepository repository;

  @override
  State<PartnersReviewsSection> createState() => _PartnersReviewsSectionState();
}

class _PartnersReviewsSectionState extends State<PartnersReviewsSection> {
  final Map<String, TextEditingController> _replyCtrls = {};

  @override
  void dispose() {
    for (final c in _replyCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _ctrlFor(String reviewId) =>
      _replyCtrls.putIfAbsent(reviewId, TextEditingController.new);

  @override
  Widget build(BuildContext context) {
    final reviews = widget.restaurant.reviews;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Reseñas de clientes',
          style: GoogleFonts.nunito(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: PartnersColors.ink,
          ),
        ),
        Text(
          'Tus respuestas aparecen inmediatamente en la ficha del restaurante en altiro.',
          style: GoogleFonts.nunito(
            fontSize: 13.2,
            color: PartnersColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 14),
        if (reviews.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: PartnersColors.line),
            ),
            child: Text(
              'Todavía no hay reseñas para este restaurante.',
              style: GoogleFonts.nunito(
                color: PartnersColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          )
        else
          for (final rev in reviews)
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        rev.author,
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        '★' * rev.stars,
                        style: const TextStyle(
                          color: Color(0xFFE0A62A),
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    rev.text,
                    style: GoogleFonts.nunito(fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  if (rev.reply.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: PartnersColors.noticeBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Respuesta del local: ${rev.reply}',
                        style: GoogleFonts.nunito(
                          fontSize: 12.8,
                          fontWeight: FontWeight.w700,
                          color: PartnersColors.noticeText,
                        ),
                      ),
                    )
                  else ...[
                    TextField(
                      controller: _ctrlFor(rev.id),
                      decoration: InputDecoration(
                        hintText: 'Responder como ${widget.restaurant.name}...',
                      ),
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton(
                      onPressed: () {
                        final text = _ctrlFor(rev.id).text.trim();
                        if (text.isEmpty) return;
                        widget.repository.replyToReview(
                          reviewId: rev.id,
                          reply: text,
                        );
                      },
                      child: const Text('Publicar respuesta'),
                    ),
                  ],
                ],
              ),
            ),
      ],
    );
  }
}

/// Módulo altiro Premium (Guía V2.0 secc. 13: transparente, validado en servidor).
class PartnersPremiumSection extends StatelessWidget {
  const PartnersPremiumSection({
    super.key,
    required this.restaurant,
    required this.repository,
  });

  final PartnerRestaurant restaurant;
  final PartnersRepository repository;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'altiro Premium',
          style: GoogleFonts.nunito(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: PartnersColors.ink,
          ),
        ),
        Text(
          'Visibilidad patrocinada y campañas de proximidad con consentimiento.',
          style: GoogleFonts.nunito(
            fontSize: 13.2,
            color: PartnersColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: PartnersColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: restaurant.premium
                      ? PartnersColors.softGreen
                      : PartnersColors.pillAmberBg,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  restaurant.premium ? 'PLAN PREMIUM ACTIVO' : 'PLAN ESTÁNDAR',
                  style: GoogleFonts.nunito(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: restaurant.premium
                        ? PartnersColors.primaryDark
                        : PartnersColors.pillAmberText,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '\$40.000 netos + IVA (19%) = \$47.600 / mes por local',
                style: GoogleFonts.nunito(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: PartnersColors.primaryDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Renovación mensual sin permanencia mínima · Reajuste anual IPC · Cancelable antes de renovar conservando beneficios hasta fin de período.',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  color: PartnersColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Divider(height: 24),
              Text(
                '• Prioridad en búsquedas cercanas con etiqueta «Patrocinado»\n'
                '• Campañas y cupones por radio de proximidad (500 m configurable)\n'
                '• Notificaciones FCM solo a usuarios con consentimiento comercial\n'
                '• Activación validada exclusivamente por backend tras pago en portal web',
                style: GoogleFonts.nunito(
                  fontSize: 13.5,
                  height: 1.55,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () async {
                  try {
                    if (restaurant.premium) {
                      await repository.cancelPremiumRenewal();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Renovación cancelada. Conservas beneficios hasta fin de período.',
                          ),
                        ),
                      );
                    } else {
                      final url = await repository.requestPremiumCheckout();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            url.isNotEmpty
                                ? 'Portal de pago Webpay generado: $url'
                                : 'Checkout Premium iniciado en servidor.',
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error Premium: $e')),
                    );
                  }
                },
                child: Text(
                  restaurant.premium
                      ? 'Cancelar renovación automática'
                      : 'Suscribirme en portal web',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
