import 'package:material_ui/material_ui.dart';

/// Design constants for Hyoshi's glass layer.
///
/// Kept separate from the liquid-glass package so the values can be shared
/// between our frost wrapper and the chrome controller.
abstract final class HyoshiGlassTokens {
  /// Default clarity: high enough to see the page behind the chrome.
  static const double defaultClarity = 0.75;

  /// A small set of blur radii, reused instead of building a new filter for
  /// every frame of a clarity slider. Indexed from clearest to frostiest.
  static const List<double> blurSigmas = [2.0, 3.0, 6.0, 16.0];

  static const double radius = 28.0;

  static const Duration motion = Duration(milliseconds: 280);

  /// Vertical drag distance before chrome collapses.
  static const double collapseThreshold = 28.0;

  /// Distance from the top of a scroll view where chrome expands again.
  static const double topEdge = 12.0;
}

/// Index into [HyoshiGlassTokens.blurSigmas] for a clarity value in 0..1.
int glassBlurIndex(double clarity) {
  if (clarity >= 0.9) return 0;
  if (clarity >= 0.6) return 1;
  if (clarity >= 0.3) return 2;
  return 3;
}

double glassTintAlpha(Brightness brightness, double clarity) {
  final base = brightness == Brightness.dark ? 0.55 : 0.45;
  final density = brightness == Brightness.dark ? 0.25 : 0.30;
  return (base + (1 - clarity) * density).clamp(0.0, 1.0);
}
