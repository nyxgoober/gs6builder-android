// SPDX-License-Identifier: LGPL-3.0-only
//
// Derived from lib/widgets/mornye_liquid_backdrop.dart in Mornye
// (https://github.com/mornyeapp/mornye), Copyright 2026 zarzet, licensed under
// the GNU Lesser General Public License, version 3 only.
//
// Modified for Hyoshi: renamed to HyoshiLiquidBackdrop; the desktop window-scale wrapper
// (GlassWindowSpace), the held-lens and pinch options and the Mornye theme
// lookups were removed; the quality is now a parameter.
//
// This file stays under the LGPL-3.0. Hyoshi as a whole is distributed under
// the AGPL-3.0. See docs/THIRD_PARTY.md and third_party/mornye/.

import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// One bounded surface of the glass package. Callers decide whether the
/// device and the user's settings allow it.
class HyoshiLiquidBackdrop extends StatelessWidget {
  const HyoshiLiquidBackdrop({
    super.key,
    required this.borderRadius,
    required this.child,
    this.quality = GlassQuality.standard,
    this.tint,
    this.blurSigma,
    this.density = 1,
    this.veil = 1,
    this.smoothCorners = true,
    this.outline = true,
  });

  /// The package's material for resting glass, calibrated against iOS 27.
  static LiquidGlassSettings material(Brightness brightness) =>
      brightness == Brightness.dark ? _dark : LiquidGlassSettings.ios27Light;

  // iOS turns the labels on dark glass dark over a bright backdrop. Hyoshi's
  // stay light, so its dark glass pulls a bright backdrop down further.
  static final _dark = LiquidGlassSettings.ios27Dark.copyWith(bodyShade: 0.55);

  /// Uses [borderRadius.topLeft] for every corner.
  final BorderRadius borderRadius;

  /// Render fidelity. Use [GlassQuality.minimal] for surfaces that scroll or
  /// repeat, and [GlassQuality.standard] or better for a few static controls.
  final GlassQuality quality;

  /// Colour laid over the backdrop exactly as given. Null keeps the
  /// material's colour and body.
  final Color? tint;

  /// Null keeps the material's blur.
  final double? blurSigma;

  /// How much of the material's frost stays: 1 is the material as calibrated,
  /// less is clearer glass and 0 is glass with no frost at all.
  final double density;

  /// How much of the material's own colour stays when there is no [tint].
  final double veil;

  /// Superellipse corners (iOS-style) instead of circular arcs.
  final bool smoothCorners;

  /// Draws the light and shade along the rim.
  final bool outline;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = material(Theme.of(context).brightness);
    final rim = outline ? 1.0 : 0.0;
    final tint = this.tint;
    final settings = base.copyWith(
      glassColor:
          tint ??
          (veil < 1
              ? base.glassColor.withValues(alpha: base.glassColor.a * veil)
              : null),
      // The adaptive body keeps the backdrop's brightness under a tint,
      // which would undo the dimming that keeps labels readable.
      bodyMode: tint == null ? base.bodyMode : GlassBodyMode.clear,
      blur: blurSigma ?? base.blur,
      frost: base.frost * density,
      rimLight: base.rimLight * rim,
      rimShade: base.rimShade * rim,
      // Cards in a list draw no shadow of their own.
      shadow: const <BoxShadow>[],
    );
    final radius = borderRadius.topLeft.x;
    return AdaptiveGlass(
      quality: quality,
      shape: smoothCorners
          ? LiquidRoundedSuperellipse(borderRadius: radius)
          : LiquidRoundedRectangle(borderRadius: radius),
      settings: settings,
      child: child,
    );
  }
}
