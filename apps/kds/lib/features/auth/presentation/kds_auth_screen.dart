import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/kds_theme.dart';
import '../domain/kds_auth_repository.dart';

/// Pantalla de acceso para personal de cocina (identidad individual por restaurante).
class KdsAuthScreen extends StatefulWidget {
  const KdsAuthScreen({
    super.key,
    required this.authRepository,
    this.projectId,
  });

  final KdsAuthRepository authRepository;
  final String? projectId;

  @override
  State<KdsAuthScreen> createState() => _KdsAuthScreenState();
}

class _KdsAuthScreenState extends State<KdsAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorMessage;

  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);
    try {
      await widget.authRepository.signInWithEmailAndPassword(
        email: _emailController.text,
        password: _passwordController.text,
      );
    } on KdsAuthFailure catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'No se pudo iniciar sesión en KDS.');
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
        decoration: const BoxDecoration(gradient: KdsColors.pageGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: KdsColors.line),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x20173C2A),
                        blurRadius: 42,
                        offset: Offset(0, 16),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Image.asset(
                                  'assets/images/altiro_logo.png',
                                  width: 36,
                                  height: 36,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'altiro KDS',
                                  style: GoogleFonts.nunito(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: KdsColors.headerDark,
                                  ),
                                ),
                              ],
                            ),
                            if (widget.projectId != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: KdsColors.softGreen,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  widget.projectId!,
                                  style: GoogleFonts.nunito(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: KdsColors.primaryDark,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Acceso de cocina',
                          style: GoogleFonts.nunito(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: KdsColors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Inicia sesión con tu cuenta individual vinculada al restaurante para ver y gestionar comandas pagadas.',
                          style: GoogleFonts.nunito(
                            fontSize: 13.5,
                            color: KdsColors.muted,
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
                              color: KdsColors.pillRedBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _errorMessage!,
                              style: GoogleFonts.nunito(
                                fontSize: 12.8,
                                fontWeight: FontWeight.w800,
                                color: KdsColors.pillRedText,
                              ),
                            ),
                          ),

                        Text(
                          'Correo electrónico',
                          style: GoogleFonts.nunito(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: KdsColors.ink,
                          ),
                        ),
                        const SizedBox(height: 5),
                        TextFormField(
                          key: const Key('kds-email-input'),
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            hintText: 'cocina@restaurante.cl',
                          ),
                          validator: (v) {
                            final email = (v ?? '').trim();
                            if (email.isEmpty || !_emailPattern.hasMatch(email)) {
                              return 'Ingresa un correo electrónico válido.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        Text(
                          'Contraseña',
                          style: GoogleFonts.nunito(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: KdsColors.ink,
                          ),
                        ),
                        const SizedBox(height: 5),
                        TextFormField(
                          key: const Key('kds-password-input'),
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            hintText: 'Tu contraseña',
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 19,
                                color: KdsColors.muted,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                          ),
                          validator: (v) {
                            if ((v ?? '').length < 6) {
                              return 'Ingresa tu contraseña (mínimo 6 caracteres).';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 18),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            key: const Key('kds-login-btn'),
                            onPressed: _submitting ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: KdsColors.headerDark,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: Text(
                              _submitting
                                  ? 'Ingresando...'
                                  : 'Ingresar a cocina →',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
