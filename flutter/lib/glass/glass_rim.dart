import 'package:material_ui/material_ui.dart';

/// The lit edge of a glass pill: bright where light enters (top left) and
/// leaves (bottom right), faint along the sides between.
///
/// Every glass button paints this same rim, whether or not it refracts, so
/// they match. A gradient stroke: no shader file and no backdrop read.
class GlassRimPainter extends CustomPainter {
  const GlassRimPainter({
    required this.radius,
    required this.brightness,
    this.strength = 1,
  });

  final double radius;
  final Brightness brightness;

  /// 0..1; disabled controls pass less than 1.
  final double strength;

  static const double _width = 1.2;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = brightness == Brightness.dark;
    final bounds = Offset.zero & size;
    Color white(double alpha) =>
        Colors.white.withValues(alpha: alpha * strength);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        bounds,
        Radius.circular(radius.clamp(0.0, size.shortestSide / 2)),
      ).deflate(_width / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _width
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            white(dark ? 0.55 : 0.95),
            white(dark ? 0.10 : 0.35),
            white(dark ? 0.08 : 0.30),
            white(dark ? 0.35 : 0.80),
          ],
          stops: const <double>[0, 0.35, 0.65, 1],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(GlassRimPainter old) =>
      radius != old.radius ||
      brightness != old.brightness ||
      strength != old.strength;
}
