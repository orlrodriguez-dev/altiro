import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/altiro_brand_logo.dart';
import '../../../core/widgets/altiro_pill.dart';
import '../../../theme/altiro_tokens.dart';
import '../../discovery/presentation/discovery_screen.dart';

/// Contenedor principal de la app cliente altiro (cabecera + cuerpo + barra inferior).
/// En móvil ocupa toda la pantalla; en escritorio/Chrome centra una columna móvil limpia.
class AltiroShell extends StatefulWidget {
  const AltiroShell({
    super.key,
    this.projectId,
  });

  final String? projectId;

  @override
  State<AltiroShell> createState() => _AltiroShellState();
}

class _AltiroShellState extends State<AltiroShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 540;

        final appContent = Scaffold(
          backgroundColor: AltiroColors.surfaceContent,
          body: SafeArea(
            child: Column(
              children: [
                // .phone-head
                Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      bottom: BorderSide(color: AltiroColors.line),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const AltiroBrandLogo(logoSize: 33, fontSize: 21),
                      if (widget.projectId != null)
                        AltiroPill(
                          label: widget.projectId!,
                          variant: AltiroPillVariant.green,
                        ),
                    ],
                  ),
                ),

                // .phone-content
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: const [
                      DiscoveryScreen(),
                      _UpcomingTabView(
                        icon: Icons.receipt_long_outlined,
                        title: 'Mis pedidos',
                        subtitle:
                            'Tus reservas y pedidos confirmados aparecerán aquí en tiempo real.',
                      ),
                      _UpcomingTabView(
                        icon: Icons.person_outline,
                        title: 'Mi perfil',
                        subtitle:
                            'Acceso, datos editables, consentimientos y tus reseñas publicadas.',
                      ),
                    ],
                  ),
                ),

                // .phone-bottom
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(color: AltiroColors.line),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: _BottomNavItem(
                          label: '⌂ Inicio',
                          selected: _selectedIndex == 0,
                          onTap: () => setState(() => _selectedIndex = 0),
                        ),
                      ),
                      Expanded(
                        child: _BottomNavItem(
                          label: '▤ Mis pedidos',
                          selected: _selectedIndex == 1,
                          onTap: () => setState(() => _selectedIndex = 1),
                        ),
                      ),
                      Expanded(
                        child: _BottomNavItem(
                          label: '♙ Mi perfil',
                          selected: _selectedIndex == 2,
                          onTap: () => setState(() => _selectedIndex = 2),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

        if (!isWide) {
          return appContent;
        }

        // Vista web centrada con el gradiente de fondo exacto del HTML V5.2
        return Container(
          decoration: const BoxDecoration(
            gradient: AltiroColors.pageBackgroundGradient,
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430, maxHeight: 860),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AltiroColors.line, width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1E173C2A),
                    blurRadius: 36,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: appContent,
            ),
          ),
        );
      },
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.nunito(
            fontSize: 12.2,
            fontWeight: FontWeight.w900,
            color: selected ? AltiroColors.primary : AltiroColors.navInactive,
          ),
        ),
      ),
    );
  }
}

class _UpcomingTabView extends StatelessWidget {
  const _UpcomingTabView({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AltiroColors.soft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: AltiroColors.primaryDark, size: 28),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: GoogleFonts.nunito(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: AltiroColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 13.5,
                color: AltiroColors.muted,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
