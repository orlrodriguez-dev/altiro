import 'package:material_ui/material_ui.dart';

import '../../theme/altiro_tokens.dart';

/// Equivalente a `.notice` y `.notice.warning` del HTML V5.2.
class AltiroNotice extends StatelessWidget {
  const AltiroNotice({
    super.key,
    required this.child,
    this.warning = false,
    this.margin = const EdgeInsets.symmetric(vertical: 8),
  });

  final Widget child;
  final bool warning;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warning ? AltiroColors.warningBg : AltiroColors.noticeBg,
        borderRadius: BorderRadius.circular(AltiroRadii.notice),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          color: warning ? AltiroColors.warningText : AltiroColors.noticeText,
          fontSize: 12.8,
          height: 1.4,
        ),
        child: child,
      ),
    );
  }
}
