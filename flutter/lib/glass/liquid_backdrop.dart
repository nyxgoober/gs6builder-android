// SPDX-License-Identifier: LGPL-3.0-only
//
// Derived from lib/widgets/mornye_liquid_backdrop.dart in Mornye
// (https://github.com/mornyeapp/mornye), Copyright 2026 zarzet, licensed under
// the GNU Lesser General Public License, version 3 only.
//
// Modified for Hyoshi: renamed to HyoshiLiquidBackdrop; the desktop window-scale
// wrapper (GlassWindowSpace) and the Mornye theme lookups were removed, and the
// quality is now a parameter. The held-lens and pinch options were restored
// (December 2026) for the glass slider and switch.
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
    this.interaction = false,
    this.progress = 1,
    this.refractionDepth = 0.30,
    this.refractiveIndex,
    this.pinch = 0,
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

  /// Renders this surface as a lens held over other glass, as a slider or
  /// switch thumb does. At [progress] <= 0 the child is returned untouched,
  /// so a control resting with no finger on it draws no glass at all.
  final bool interaction;
  final double progress;

  /// The lens's bend depth, relative to the package's calibrated 0.30.
  final double refractionDepth;

  /// Overrides the material's refractive index for the lens.
  final double? refractiveIndex;

  /// How far the lens draws its backdrop in from its ends, 0..1.
  final double pinch;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (interaction && progress <= 0) return child;
    final effect = interaction ? progress.clamp(0.0, 1.0) : 1.0;
    final base = interaction
        ? LiquidGlassSettings.ios27Indicator
        : material(Theme.of(context).brightness);
    final rim = outline ? 1.0 : 0.0;
    final tint = this.tint;
    final settings = base.copyWith(
      visibility: effect,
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
      thickness: interaction
          ? base.thickness * refractionDepth / 0.30
          : null,
      refractiveIndex: refractiveIndex,
      rimLight: base.rimLight * rim,
      rimShade: base.rimShade * rim,
      // Cards in a list draw no shadow of their own. A lens's shadow is
      // drawn by the control that lifts it.
      shadow: const <BoxShadow>[],
    );
    final radius = borderRadius.topLeft.x;
    final glass = AdaptiveGlass(
      quality: quality,
      shape: smoothCorners
          ? LiquidRoundedSuperellipse(borderRadius: radius)
          : LiquidRoundedRectangle(borderRadius: radius),
      settings: pinch > 0 ? settings.copyWithPinch(pinch) : settings,
      child: child,
    );
    if (!interaction) return glass;
    // A held lens must keep refracting even when the system would otherwise
    // flatten glass; the caller has already weighed accessibility settings.
    return GlassAccessibilityScope(
      reduceMotion: MediaQuery.disableAnimationsOf(context),
      reduceTransparency: false,
      child: glass,
    );
  }
}
