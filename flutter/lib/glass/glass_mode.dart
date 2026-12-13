import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

/// Whether the app is in the liquid-glass interface style. Widgets that have a
/// glass variant read this instead of taking a flag.
class HyoshiGlassMode extends InheritedWidget {
  const HyoshiGlassMode({
    super.key,
    required this.liquid,
    this.backdrop = false,
    required super.child,
  });

  final bool liquid;

  /// True when a [HyoshiBackground] is drawn behind the pages, so page chrome
  /// must not paint over it.
  final bool backdrop;

  static HyoshiGlassMode? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HyoshiGlassMode>();

  static bool of(BuildContext context) => _of(context)?.liquid ?? false;

  static bool backdropOf(BuildContext context) =>
      _of(context)?.backdrop ?? false;

  @override
  bool updateShouldNotify(HyoshiGlassMode old) =>
      liquid != old.liquid || backdrop != old.backdrop;
}

/// What sits behind the pages, and so what the glass bends: the user's
/// gradient, or else a soft wash of the theme's colours.
///
/// Sits in its own repaint boundary, so scrolling never repaints it.
class HyoshiBackground extends StatelessWidget {
  const HyoshiBackground({
    super.key,
    this.gradient,
    this.begin = Alignment.topCenter,
    this.strength = 0.7,
  });

  /// Two or more colours, or null for the theme wash.
  final List<Color>? gradient;

  /// Where the first colour starts; the last one ends opposite.
  final Alignment begin;

  /// How much of the gradient shows over the theme's surface, 0..1. Lower
  /// keeps text easier to read.
  final double strength;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = gradient;
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _BackgroundPainter(
          base: scheme.surface,
          gradient: colors == null
              ? null
              : <Color>[
                  for (final c in colors)
                    Color.lerp(scheme.surface, c, strength)!,
                ],
          begin: begin,
          wash: <Color>[
            scheme.primaryContainer,
            scheme.tertiaryContainer,
            scheme.secondaryContainer,
          ],
          washAlpha: theme.brightness == Brightness.dark ? 0.40 : 0.70,
        ),
      ),
    );
  }
}

class _BackgroundPainter extends CustomPainter {
  const _BackgroundPainter({
    required this.base,
    required this.gradient,
    required this.begin,
    required this.wash,
    required this.washAlpha,
  });

  final Color base;
  final List<Color>? gradient;
  final Alignment begin;
  final List<Color> wash;
  final double washAlpha;

  static const List<(Alignment, double)> _glows = <(Alignment, double)>[
    (Alignment(-0.9, -0.85), 1.0),
    (Alignment(1.0, -0.1), 0.9),
    (Alignment(-0.4, 1.0), 1.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final colors = gradient;
    if (colors != null) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: begin,
            end: Alignment(-begin.x, -begin.y),
            colors: colors,
          ).createShader(rect),
      );
      return;
    }
    canvas.drawRect(rect, Paint()..color = base);
    for (var i = 0; i < _glows.length; i++) {
      final (center, radius) = _glows[i];
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: center,
            radius: radius,
            colors: <Color>[
              wash[i].withValues(alpha: washAlpha),
              wash[i].withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(_BackgroundPainter old) =>
      base != old.base ||
      begin != old.begin ||
      washAlpha != old.washAlpha ||
      !listEquals(gradient, old.gradient) ||
      !listEquals(wash, old.wash);
}
