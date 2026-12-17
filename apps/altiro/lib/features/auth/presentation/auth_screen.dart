import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/altiro_toast.dart';
import '../../../core/widgets/altiro_pill.dart';
import '../../../theme/altiro_tokens.dart';
import '../domain/auth_repository.dart';

/// Pantalla de Acceso y Registro (Login / Crear cuenta) fiel a `.auth-layout` del HTML V5.2.
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.authRepository,
    this.projectId,
  });

  final AuthRepository authRepository;
  final String? projectId;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorMessage;

  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _toggleMode() {
    setState(() {
      _isRegisterMode = !_isRegisterMode;
      _errorMessage = null;
    });
  }

  Future<void> _submit() async {
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);
    try {
      if (_isRegisterMode) {
        await widget.authRepository.registerWithEmailAndPassword(
          name: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
        );
      } else {
        await widget.authRepository.signInWithEmailAndPassword(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage =
            'Ocurrió un error inesperado al autenticar. Intenta nuevamente.',
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (!_emailPattern.hasMatch(email)) {
      setState(
        () => _errorMessage =
            'Ingresa tu correo electrónico válido para enviarte el enlace de recuperación.',
      );
      return;
    }
    setState(() {
      _errorMessage = null;
      _submitting = true;
    });
    try {
      await widget.authRepository.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      showAltiroToast(
        context,
        'Si existe una cuenta con ese correo, enviamos instrucciones de recuperación.',
      );
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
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
        decoration: const BoxDecoration(
          gradient: AltiroColors.pageBackgroundGradient,
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 860;
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isWide ? 32 : 16,
                  vertical: isWide ? 28 : 16,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1080),
                    child: isWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(child: _AuthStoryCard(compact: false)),
                              const SizedBox(width: 36),
                              SizedBox(
                                width: 440,
                                child: _buildAuthCard(),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              const _AuthStoryCard(compact: true),
                              const SizedBox(height: 16),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 460),
                                child: _buildAuthCard(),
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

  Widget _buildAuthCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AltiroColors.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x20244E30),
            blurRadius: 50,
            offset: Offset(0, 18),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const AltiroPill(
                  label: 'CUENTA ALTIRO',
                  variant: AltiroPillVariant.green,
                ),
                if (widget.projectId != null)
                  Text(
                    widget.projectId!,
                    style: GoogleFonts.nunito(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AltiroColors.muted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              _isRegisterMode ? 'Crea tu cuenta' : '¡Bienvenido a altiro!',
              style: GoogleFonts.nunito(
                fontSize: 27,
                fontWeight: FontWeight.w900,
                color: AltiroColors.ink,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              _isRegisterMode
                  ? 'Regístrate para reservar, pedir antes de llegar y seguir tu comida.'
                  : 'Ingresa con tu correo y contraseña para comenzar.',
              style: GoogleFonts.nunito(
                fontSize: 14,
                color: AltiroColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 18),

            if (_errorMessage != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AltiroColors.pillRedBg,
                  borderRadius: BorderRadius.circular(AltiroRadii.notice),
                ),
                child: Text(
                  _errorMessage!,
                  style: GoogleFonts.nunito(
                    fontSize: 12.8,
                    fontWeight: FontWeight.w800,
                    color: AltiroColors.pillRedText,
                  ),
                ),
              ),

            if (_isRegisterMode) ...[
              _AuthLabel('Tu nombre'),
              TextFormField(
                key: const Key('auth-name-input'),
                controller: _nameController,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(
                  hintText: 'Por ejemplo, Camila',
                ),
                validator: (v) {
                  if ((v ?? '').trim().length < 2) {
                    return 'Ingresa tu nombre (mínimo 2 caracteres).';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
            ],

            _AuthLabel('Correo electrónico'),
            TextFormField(
              key: const Key('auth-email-input'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                hintText: 'tu@correo.cl',
              ),
              validator: (v) {
                final email = (v ?? '').trim();
                if (email.isEmpty) {
                  return 'Ingresa tu correo electrónico.';
                }
                if (!_emailPattern.hasMatch(email)) {
                  return 'Revisa el formato del correo electrónico.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            _AuthLabel('Contraseña'),
            TextFormField(
              key: const Key('auth-password-input'),
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: _isRegisterMode
                    ? 'Mínimo 6 caracteres'
                    : 'Tu contraseña',
                suffixIcon: IconButton(
                  tooltip: _obscurePassword
                      ? 'Mostrar contraseña'
                      : 'Ocultar contraseña',
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                    color: AltiroColors.muted,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              validator: (v) {
                final pass = v ?? '';
                if (pass.isEmpty) {
                  return 'Ingresa tu contraseña.';
                }
                if (pass.length < 6) {
                  return 'La contraseña debe tener al menos 6 caracteres.';
                }
                return null;
              },
            ),

            if (!_isRegisterMode)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _submitting ? null : _resetPassword,
                  child: Text(
                    '¿Olvidaste tu contraseña?',
                    style: GoogleFonts.nunito(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AltiroColors.primaryDark,
                    ),
                  ),
                ),
              )
            else
              const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                key: const Key('auth-submit-btn'),
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  textStyle: GoogleFonts.nunito(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                child: Text(
                  _submitting
                      ? (_isRegisterMode
                          ? 'Creando cuenta...'
                          : 'Ingresando...')
                      : (_isRegisterMode
                          ? 'Crear cuenta y continuar →'
                          : 'Iniciar sesión →'),
                ),
              ),
            ),

            const SizedBox(height: 16),

            Center(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                children: [
                  Text(
                    _isRegisterMode
                        ? '¿Ya tienes una cuenta?'
                        : '¿No tienes cuenta?',
                    style: GoogleFonts.nunito(
                      fontSize: 13.5,
                      color: AltiroColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  InkWell(
                    key: const Key('auth-mode-toggle'),
                    onTap: _submitting ? null : _toggleMode,
                    child: Text(
                      _isRegisterMode ? 'Inicia sesión' : 'Regístrate aquí',
                      style: GoogleFonts.nunito(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: AltiroColors.primaryDark,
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

class _AuthLabel extends StatelessWidget {
  const _AuthLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        text,
        style: GoogleFonts.nunito(
          fontSize: 13.2,
          fontWeight: FontWeight.w900,
          color: AltiroColors.ink,
        ),
      ),
    );
  }
}

class _AuthStoryCard extends StatelessWidget {
  const _AuthStoryCard({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: compact ? 220 : 520),
      padding: EdgeInsets.all(compact ? 24 : 42),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF287E40),
            Color(0xFF349A4B),
            Color(0xFF50B664),
          ],
          stops: [0.0, 0.65, 1.0],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x30176E33),
            blurRadius: 48,
            offset: Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/altiro_logo.png',
                    width: compact ? 42 : 54,
                    height: compact ? 42 : 54,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'altiro',
                    style: GoogleFonts.nunito(
                      fontSize: compact ? 26 : 33,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: -0.8,
                    ),
                  ),
                ],
              ),
              SizedBox(height: compact ? 14 : 42),
              Text(
                'PEDIDOS EN RUTA · COLACIÓN SIN ESPERAS',
                style: GoogleFonts.nunito(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.8,
                  color: const Color(0xFFD9FCE2),
                ),
              ),
              const SizedBox(height: 12),
              RichText(
                text: TextSpan(
                  style: GoogleFonts.nunito(
                    fontSize: compact ? 34 : 52,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                    letterSpacing: -1.4,
                    color: Colors.white,
                  ),
                  children: const [
                    TextSpan(text: 'Tu tiempo vale.\n'),
                    TextSpan(
                      text: 'Come altiro.',
                      style: TextStyle(color: Color(0xFFFFE3B0)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Descubre restaurantes cercanos, programa tu llegada y disfruta tu comida sin esperas innecesarias.',
                style: GoogleFonts.nunito(
                  fontSize: compact ? 13.8 : 16,
                  color: const Color(0xFFE7F8EC),
                  height: 1.55,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (!compact) ...[
            const SizedBox(height: 28),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _BenefitRow('📍 Restaurantes cercanos con carta en CLP'),
                const SizedBox(height: 8),
                _BenefitRow('🍽️ Reservas y pedidos individuales o grupales'),
                const SizedBox(height: 8),
                _BenefitRow('🕒 Seguimiento real de preparación'),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                for (final emoji in ['🍔', '🍕', '🥡', '🌭'])
                  Container(
                    margin: const EdgeInsets.only(left: 10),
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: const Color(0x28FFFFFF),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(emoji, style: const TextStyle(fontSize: 24)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.nunito(
        fontSize: 14.5,
        fontWeight: FontWeight.w800,
        color: Colors.white,
      ),
    );
  }
}
