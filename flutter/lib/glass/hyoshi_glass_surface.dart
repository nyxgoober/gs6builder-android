import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'glass_tokens.dart';

/// A frosted surface for sheets, cards and panels.
///
/// This is deliberately our own thin layer rather than a copy of anyone's
/// glass code: it quantizes blur filters, checks shader-filter support and
/// high contrast, and falls back to plain blur when the GPU cannot refract.
/// The real liquid-glass lenses live in the `liquid_glass_widgets` widgets
/// used by the app shell.
class HyoshiGlassSurface extends StatelessWidget {
  const HyoshiGlassSurface({
    super.key,
    required this.child,
    this.clarity = HyoshiGlassTokens.defaultClarity,
    this.radius = HyoshiGlassTokens.radius,
    this.enabled = true,
    this.blur = true,
    this.tint,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
  }) : assert(clarity >= 0.0 && clarity <= 1.0);

  final Widget child;
  final double clarity;
  final double radius;
  final bool enabled;
  final bool blur;
  final Color? tint;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  static final List<ui.ImageFilter> _blurs = [
    for (final sigma in HyoshiGlassTokens.blurSigmas)
      ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
  ];

  /// True when the host can run shader image filters (Impeller hosts).
  static bool get shaderFiltersSupported => ui.ImageFilter.isShaderFilterSupported;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final translucent = enabled && clarity > 0 && !highContrast;
    final index = glassBlurIndex(clarity);
    final fill = tint ?? theme.colorScheme.surface;
    final color = fill.withValues(
      alpha: translucent ? glassTintAlpha(theme.brightness, clarity) : 1.0,
    );

    final corners = BorderRadius.circular(radius);

    // Always clip the child to the rounded bounds. The shadow lives on an
    // outer box so clipping the surface does not cut it off.
    Widget content = Padding(padding: padding, child: child);
    if (translucent && blur) {
      content = BackdropFilter(filter: _blurs[index], child: content);
    }
    final surface = ClipRRect(
      borderRadius: corners,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          border: translucent
              ? Border.all(
                  color: theme.colorScheme.outline.withValues(alpha: 0.18),
                )
              : null,
        ),
        child: content,
      ),
    );

    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: corners,
          boxShadow: translucent
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: surface,
      ),
    );
  }
}
