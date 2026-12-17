import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/partners_theme.dart';
import '../domain/partners_auth_repository.dart';

/// Pantalla de acceso y alta empresarial para altiro Partners.
class PartnersAuthScreen extends StatefulWidget {
  const PartnersAuthScreen({
    super.key,
    required this.authRepository,
    this.projectId,
  });

  final PartnersAuthRepository authRepository;
  final String? projectId;

  @override
  State<PartnersAuthScreen> createState() => _PartnersAuthScreenState();
}

class _PartnersAuthScreenState extends State<PartnersAuthScreen> {
  static const List<String> _emojis = ['🍔', '🌭', '🍕', '🍣', '🥡', '🍽️', '☕'];
  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final _formKey = GlobalKey<FormState>();
  final _adminNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _restNameController = TextEditingController();
  final _restTypeController = TextEditingController();
  final _restDescController = TextEditingController();

  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  bool _includeKitchenRole = true;
  String _selectedEmoji = '🍔';
  bool _submitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _adminNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _restNameController.dispose();
    _restTypeController.dispose();
    _restDescController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);
    try {
      if (_isRegisterMode) {
        await widget.authRepository.registerAdminWithRestaurant(
          adminName: _adminNameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          restaurant: NewRestaurantRegistration(
            name: _restNameController.text,
            type: _restTypeController.text,
            emoji: _selectedEmoji,
            description: _restDescController.text.trim().isEmpty
                ? _restTypeController.text.trim()
                : _restDescController.text.trim(),
            includeKitchenRole: _includeKitchenRole,
          ),
        );
      } else {
        await widget.authRepository.signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }
    } on PartnersAuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = 'No se pudo completar el acceso: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: PartnersColors.pageGradient),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 900;
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isWide ? 32 : 16,
                  vertical: 20,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1080),
                    child: isWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _PartnersHero(compact: false)),
                              const SizedBox(width: 32),
                              SizedBox(width: 470, child: _buildCard()),
                            ],
                          )
                        : Column(
                            children: [
                              const _PartnersHero(compact: true),
                              const SizedBox(height: 16),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 480),
                                child: _buildCard(),
                              ),
                            ],
                          ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCard() {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: PartnersColors.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1E173C2A),
            blurRadius: 44,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: PartnersColors.softGreen,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    'ALTIRO PARTNERS',
                    style: GoogleFonts.nunito(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: PartnersColors.primaryDark,
                    ),
                  ),
                ),
                if (widget.projectId != null)
                  Text(
                    widget.projectId!,
                    style: GoogleFonts.nunito(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: PartnersColors.muted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              _isRegisterMode
                  ? 'Registrar mi restaurante'
                  : 'Panel de administración',
              style: GoogleFonts.nunito(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: PartnersColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _isRegisterMode
                  ? 'Crea tu cuenta empresarial, da de alta tu local en altiro y habilita tu equipo de cocina.'
                  : 'Inicia sesión con tu cuenta autorizada de restaurante.',
              style: GoogleFonts.nunito(
                fontSize: 13.5,
                color: PartnersColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            if (_errorMessage != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: PartnersColors.pillRedBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _errorMessage!,
                  style: GoogleFonts.nunito(
                    fontSize: 12.6,
                    fontWeight: FontWeight.w800,
                    color: PartnersColors.pillRedText,
                  ),
                ),
              ),

            if (_isRegisterMode) ...[
              _Label('Nombre del administrador'),
              TextFormField(
                key: const Key('partners-admin-name'),
                controller: _adminNameController,
                decoration: const InputDecoration(
                  hintText: 'Ej.: Jorge Sereño',
                ),
                validator: (v) => (v ?? '').trim().length < 2
                    ? 'Ingresa tu nombre (mínimo 2 caracteres).'
                    : null,
              ),
              const SizedBox(height: 10),
            ],

            _Label('Correo empresarial'),
            TextFormField(
              key: const Key('partners-email'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'admin@mirestaurante.cl',
              ),
              validator: (v) {
                final email = (v ?? '').trim();
                if (email.isEmpty || !_emailPattern.hasMatch(email)) {
                  return 'Ingresa un correo electrónico válido.';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),

            _Label('Contraseña'),
            TextFormField(
              key: const Key('partners-password'),
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                hintText: _isRegisterMode
                    ? 'Mínimo 6 caracteres'
                    : 'Tu contraseña',
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                    color: PartnersColors.muted,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              validator: (v) => (v ?? '').length < 6
                  ? 'La contraseña debe tener al menos 6 caracteres.'
                  : null,
            ),

            if (_isRegisterMode) ...[
              const Divider(height: 24),
              Text(
                'Datos del restaurante',
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: PartnersColors.primaryDark,
                ),
              ),
              const SizedBox(height: 8),
              _Label('Nombre del restaurante'),
              TextFormField(
                key: const Key('partners-rest-name'),
                controller: _restNameController,
                decoration: const InputDecoration(
                  hintText: 'Ej.: La Picada del Centro',
                ),
                validator: (v) => (v ?? '').trim().length < 2
                    ? 'Ingresa el nombre del restaurante.'
                    : null,
              ),
              const SizedBox(height: 10),
              _Label('Rubro o especialidad'),
              TextFormField(
                key: const Key('partners-rest-type'),
                controller: _restTypeController,
                decoration: const InputDecoration(
                  hintText: 'Ej.: Comida chilena y almuerzos',
                ),
                validator: (v) => (v ?? '').trim().length < 2
                    ? 'Indica el tipo de cocina.'
                    : null,
              ),
              const SizedBox(height: 10),
              _Label('Ícono representativo'),
              Wrap(
                spacing: 8,
                children: [
                  for (final emoji in _emojis)
                    InkWell(
                      onTap: () => setState(() => _selectedEmoji = emoji),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _selectedEmoji == emoji
                              ? PartnersColors.softGreen
                              : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _selectedEmoji == emoji
                                ? PartnersColors.primary
                                : PartnersColors.line,
                            width: _selectedEmoji == emoji ? 2 : 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(emoji, style: const TextStyle(fontSize: 20)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Material(
                type: MaterialType.transparency,
                child: CheckboxListTile(
                  key: const Key('partners-include-kitchen'),
                  value: _includeKitchenRole,
                  onChanged: (v) =>
                      setState(() => _includeKitchenRole = v ?? true),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    'Activar también permiso de cocina (altiro KDS) para mi cuenta',
                    style: GoogleFonts.nunito(
                      fontSize: 12.6,
                      fontWeight: FontWeight.w700,
                      color: PartnersColors.ink,
                    ),
                  ),
                ),
              ),
            ] else
              const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                key: const Key('partners-submit-btn'),
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  _submitting
                      ? (_isRegisterMode
                          ? 'Registrando local...'
                          : 'Ingresando...')
                      : (_isRegisterMode
                          ? 'Crear cuenta y registrar local →'
                          : 'Ingresar a Partners →'),
                ),
              ),
            ),
            const SizedBox(height: 14),

            Center(
              child: Wrap(
                spacing: 4,
                children: [
                  Text(
                    _isRegisterMode
                        ? '¿Ya tienes cuenta empresarial?'
                        : '¿Quieres sumar tu restaurante?',
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  InkWell(
                    key: const Key('partners-mode-toggle'),
                    onTap: _submitting
                        ? null
                        : () => setState(() {
                              _isRegisterMode = !_isRegisterMode;
                              _errorMessage = null;
                            }),
                    child: Text(
                      _isRegisterMode ? 'Inicia sesión' : 'Registra tu local',
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: PartnersColors.primaryDark,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text,
        style: GoogleFonts.nunito(
          fontSize: 12.8,
          fontWeight: FontWeight.w900,
          color: PartnersColors.ink,
        ),
      ),
    );
  }
}

class _PartnersHero extends StatelessWidget {
  const _PartnersHero({required this.compact});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 22 : 40),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F382C), Color(0xFF286E40), Color(0xFF369C4A)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x28173C2A),
            blurRadius: 42,
            offset: Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/altiro_logo.png',
                width: compact ? 38 : 48,
                height: compact ? 38 : 48,
              ),
              const SizedBox(width: 10),
              Text(
                'altiro Partners',
                style: GoogleFonts.nunito(
                  fontSize: compact ? 22 : 28,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 12 : 34),
          Text(
            'GESTIÓN DE RESTAURANTES',
            style: GoogleFonts.nunito(
              fontSize: 11.2,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.6,
              color: const Color(0xFFD9FCE2),
            ),
          ),
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              style: GoogleFonts.nunito(
                fontSize: compact ? 28 : 42,
                fontWeight: FontWeight.w900,
                height: 1.08,
                color: Colors.white,
              ),
              children: const [
                TextSpan(text: 'Coordina tu salón.\n'),
                TextSpan(
                  text: 'Atiende sin cuellos.',
                  style: TextStyle(color: Color(0xFFFFE3B0)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Administra carta en CLP, capacidad mixta, reservas en tiempo real, reseñas, tu equipo de cocina en altiro KDS y altiro Premium.',
            style: GoogleFonts.nunito(
              fontSize: compact ? 13.5 : 15,
              color: const Color(0xFFE7F8EC),
              height: 1.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
