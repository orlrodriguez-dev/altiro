import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/altiro_toast.dart';
import '../../../core/widgets/altiro_notice.dart';
import '../../../theme/altiro_tokens.dart';
import '../../discovery/domain/restaurant_model.dart';
import '../../discovery/domain/restaurants_repository.dart';
import '../../orders/domain/orders_repository.dart';
import '../domain/profile_repository.dart';

/// Pantalla "Mi perfil" con modo lectura/edición validado e historial de reseñas (fiel a V5.2).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.profileRepository,
    required this.restaurantsRepository,
    required this.ordersRepository,
    required this.onOpenOrder,
    this.onSignOut,
  });

  final ProfileRepository profileRepository;
  final RestaurantsRepository restaurantsRepository;
  final OrdersRepository ordersRepository;
  final ValueChanged<String> onOpenOrder;
  final Future<void> Function()? onSignOut;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _editing = false;
  bool _saving = false;

  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp _phonePattern = RegExp(r'^[+\d\s\-()]{8,18}$');

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _enterEditMode() {
    final p = widget.profileRepository.profile;
    _nameController.text = p.name;
    _emailController.text = p.email;
    _phoneController.text = p.phone;
    setState(() => _editing = true);
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);
    try {
      await widget.profileRepository.updateProfile(
        name: _nameController.text,
        email: _emailController.text,
        phone: _phoneController.text,
      );
      if (!mounted) return;
      setState(() => _editing = false);
      showAltiroToast(
        context,
        'Datos guardados. Tu perfil vuelve a modo lectura.',
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.profileRepository,
        widget.restaurantsRepository,
        widget.ordersRepository,
      ]),
      builder: (context, _) {
        final profile = widget.profileRepository.profile;
        final ownedOrderIds =
            widget.ordersRepository.orders.map((o) => o.id).toSet();
        final myReviews = <({
          RestaurantSummary restaurant,
          RestaurantReviewSummary review,
        })>[];
        for (final r in widget.restaurantsRepository.restaurants) {
          for (final rev in r.reviews) {
            if (rev.orderId != null && ownedOrderIds.contains(rev.orderId)) {
              myReviews.add((restaurant: r, review: rev));
            }
          }
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AltiroSpacing.content),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // .profile-head
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mi perfil',
                          style: GoogleFonts.nunito(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: AltiroColors.ink,
                          ),
                        ),
                        Text(
                          'Datos de tu cuenta altiro',
                          style: GoogleFonts.nunito(
                            fontSize: 12.6,
                            color: AltiroColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    key: const Key('profile-edit-toggle'),
                    onPressed: _editing
                        ? () => setState(() => _editing = false)
                        : _enterEditMode,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AltiroRadii.sm),
                      ),
                      textStyle: GoogleFonts.nunito(
                        fontSize: 11.6,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    child: Text(_editing ? 'Cancelar' : '✎ Editar'),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Avatar + nombre
              Row(
                children: [
                  Container(
                    width: 45,
                    height: 45,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDEF0E3),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      profile.initial,
                      style: GoogleFonts.nunito(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF267C43),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.displayName,
                          style: GoogleFonts.nunito(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AltiroColors.ink,
                          ),
                        ),
                        Text(
                          'Cuenta altiro',
                          style: GoogleFonts.nunito(
                            fontSize: 12.2,
                            color: AltiroColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Tarjeta de lectura o formulario de edición (.profile-summary)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FBF8),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AltiroColors.line),
                ),
                child: _editing
                    ? Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _FieldLabel('Nombre para el perfil y las reseñas'),
                            TextFormField(
                              key: const Key('profile-name-input'),
                              controller: _nameController,
                              decoration: const InputDecoration(
                                hintText: 'Tu nombre',
                              ),
                              validator: (v) {
                                if ((v ?? '').trim().length < 2) {
                                  return 'Ingresa un nombre de al menos 2 caracteres.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 10),
                            _FieldLabel('Correo electrónico'),
                            TextFormField(
                              key: const Key('profile-email-input'),
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                hintText: 'ejemplo@correo.cl',
                              ),
                              validator: (v) {
                                final val = (v ?? '').trim();
                                if (val.isNotEmpty &&
                                    !_emailPattern.hasMatch(val)) {
                                  return 'Revisa el formato del correo electrónico.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 10),
                            _FieldLabel('Teléfono'),
                            TextFormField(
                              key: const Key('profile-phone-input'),
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                hintText: '+56 9 1234 5678',
                              ),
                              validator: (v) {
                                final val = (v ?? '').trim();
                                if (val.isNotEmpty &&
                                    !_phonePattern.hasMatch(val)) {
                                  return 'Ingresa un teléfono válido (ej.: +56 9 1234 5678).';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ElevatedButton(
                                  key: const Key('profile-save-btn'),
                                  onPressed: _saving ? null : _saveProfile,
                                  child: Text(
                                    _saving ? 'Guardando...' : 'Guardar cambios',
                                  ),
                                ),
                                OutlinedButton(
                                  onPressed: () =>
                                      setState(() => _editing = false),
                                  child: const Text('Cancelar'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _ProfileReadLine(
                            label: 'Nombre visible',
                            value: profile.displayName,
                            isFirst: true,
                          ),
                          _ProfileReadLine(
                            label: 'Correo electrónico',
                            value: profile.email.isEmpty
                                ? 'No informado'
                                : profile.email,
                          ),
                          _ProfileReadLine(
                            label: 'Teléfono',
                            value: profile.phone.isEmpty
                                ? 'No informado'
                                : profile.phone,
                          ),
                        ],
                      ),
              ),

              const AltiroNotice(
                child: Text(
                  'Tus futuras reseñas se publicarán con el nombre guardado en tu perfil.',
                ),
              ),

              const SizedBox(height: 6),
              Text(
                'Mis valoraciones (${myReviews.length})',
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: AltiroColors.primaryDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Aquí puedes revisar tus comentarios y las respuestas recibidas de los restaurantes.',
                style: GoogleFonts.nunito(
                  fontSize: 12.4,
                  color: AltiroColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),

              if (myReviews.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 28,
                    horizontal: 8,
                  ),
                  child: Center(
                    child: Text(
                      'Aún no has publicado reseñas. Cuando completes un pedido, podrás evaluarlo y consultar aquí las respuestas del local.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 13.2,
                        color: AltiroColors.muted,
                        fontWeight: FontWeight.w600,
                        height: 1.5,
                      ),
                    ),
                  ),
                )
              else
                for (final entry in myReviews)
                  _ProfileReviewCard(
                    restaurant: entry.restaurant,
                    review: entry.review,
                    onOpenOrder: entry.review.orderId == null
                        ? null
                        : () => widget.onOpenOrder(entry.review.orderId!),
                  ),

              if (widget.onSignOut != null) ...[
                const Divider(height: 28, color: AltiroColors.line),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const Key('profile-signout-btn'),
                    onPressed: () => widget.onSignOut!(),
                    icon: const Icon(Icons.logout_rounded, size: 17),
                    label: const Text('Cerrar sesión'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AltiroColors.accentCoral,
                      side: const BorderSide(color: Color(0xFFF3B8AE)),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text,
        style: GoogleFonts.nunito(
          fontSize: 12.4,
          fontWeight: FontWeight.w900,
          color: AltiroColors.ink,
        ),
      ),
    );
  }
}

class _ProfileReadLine extends StatelessWidget {
  const _ProfileReadLine({
    required this.label,
    required this.value,
    this.isFirst = false,
  });

  final String label;
  final String value;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(top: isFirst ? 0 : 10, bottom: 10),
      decoration: isFirst
          ? null
          : const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFE1E9E2))),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 11.4,
              fontWeight: FontWeight.w900,
              color: AltiroColors.muted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: 14.4,
              fontWeight: FontWeight.w800,
              color: AltiroColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileReviewCard extends StatelessWidget {
  const _ProfileReviewCard({
    required this.restaurant,
    required this.review,
    this.onOpenOrder,
  });

  final RestaurantSummary restaurant;
  final RestaurantReviewSummary review;
  final VoidCallback? onOpenOrder;

  @override
  Widget build(BuildContext context) {
    final filled = '★' * review.stars;
    final empty = '☆' * (5 - review.stars).clamp(0, 5);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AltiroRadii.card),
        border: Border.all(color: AltiroColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${restaurant.emoji} ${restaurant.name}',
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AltiroColors.ink,
                  ),
                ),
              ),
              Text(
                '$filled$empty',
                style: GoogleFonts.nunito(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: AltiroColors.starGreen,
                ),
              ),
            ],
          ),
          Text(
            'Publicado como ${review.author}',
            style: GoogleFonts.nunito(
              fontSize: 11.8,
              color: AltiroColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            review.text,
            style: GoogleFonts.nunito(
              fontSize: 13.5,
              color: AltiroColors.ink,
            ),
          ),
          if (review.reply.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0xFFEDF7EF),
                borderRadius: BorderRadius.circular(8),
                border: const Border(
                  left: BorderSide(color: AltiroColors.primary, width: 3),
                ),
              ),
              child: Text(
                '↩ Respuesta de ${restaurant.name}: ${review.reply}',
                style: GoogleFonts.nunito(
                  fontSize: 12.6,
                  color: AltiroColors.ink,
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Este restaurante aún no ha respondido.',
                style: GoogleFonts.nunito(
                  fontSize: 11.8,
                  color: AltiroColors.muted,
                ),
              ),
            ),
          if (onOpenOrder != null) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: onOpenOrder,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
              child: const Text('Ver pedido asociado'),
            ),
          ],
        ],
      ),
    );
  }
}
