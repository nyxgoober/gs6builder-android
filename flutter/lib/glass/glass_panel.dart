import 'package:material_ui/material_ui.dart';

import 'glass_rim.dart';
import 'liquid_backdrop.dart';

/// The glass behind menus and dialogs: heavily tinted so text stays readable,
/// with the same rim as the buttons. Solid when high contrast is on.
class HyoshiGlassPanel extends StatelessWidget {
  const HyoshiGlassPanel({
    super.key,
    required this.radius,
    required this.child,
  });

  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final shape = BorderRadius.circular(radius);
    // Ink has to paint above the glass tint.
    final content = Material(type: MaterialType.transparency, child: child);
    if (MediaQuery.highContrastOf(context)) {
      return Material(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: shape,
        clipBehavior: Clip.antiAlias,
        child: child,
      );
    }
    return CustomPaint(
      foregroundPainter: GlassRimPainter(
        radius: radius,
        brightness: theme.brightness,
      ),
      child: HyoshiLiquidBackdrop(
        borderRadius: shape,
        tint: (dark ? const Color(0xFF414141) : Colors.white).withValues(
          alpha: 0.80,
        ),
        smoothCorners: false,
        outline: false,
        child: ClipRRect(borderRadius: shape, child: content),
      ),
    );
  }
}
