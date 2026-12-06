import 'package:material_ui/material_ui.dart';

/// Whether the app is in the liquid-glass interface style. Widgets that have a
/// glass variant read this instead of taking a flag.
class HyoshiGlassMode extends InheritedWidget {
  const HyoshiGlassMode({super.key, required this.liquid, required super.child});

  final bool liquid;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HyoshiGlassMode>()?.liquid ??
      false;

  @override
  bool updateShouldNotify(HyoshiGlassMode old) => liquid != old.liquid;
}

/// A soft field of colour behind the pages, so glass has something to bend.
/// Plain gradients: no shader and no backdrop read of its own.
class HyoshiAmbient extends StatelessWidget {
  const HyoshiAmbient({super.key, required this.child});

  final Widget child;

  static Widget _glow(Alignment at, Color color, double radius) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: at,
            radius: radius,
            colors: <Color>[color, color.withValues(alpha: 0)],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final strength = Theme.of(context).brightness == Brightness.dark ? 0.40 : 0.70;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        ColoredBox(color: scheme.surface),
        _glow(const Alignment(-0.9, -0.85), scheme.primaryContainer.withValues(alpha: strength), 1.0),
        _glow(const Alignment(1.0, -0.1), scheme.tertiaryContainer.withValues(alpha: strength), 0.9),
        _glow(const Alignment(-0.4, 1.0), scheme.secondaryContainer.withValues(alpha: strength), 1.0),
        child,
      ],
    );
  }
}
