// SPDX-License-Identifier: LGPL-3.0-only
//
// Derived from lib/widgets/app_switch.dart in Mornye
// (https://github.com/mornyeapp/mornye), Copyright 2026 zarzet, licensed under
// the GNU Lesser General Public License, version 3 only.
//
// Modified for Hyoshi (December 2026): only the phone glass switch; no Riverpod,
// Material expressive, desktop or icon variants. The lens is allowed by
// Hyoshi's interface style, app motion presets became local springs, and the
// lens is drawn with HyoshiLiquidBackdrop.
//
// This file stays under the LGPL-3.0. Hyoshi as a whole is distributed under
// the AGPL-3.0. See docs/THIRD_PARTY.md and third_party/mornye/.

import 'dart:async';

import 'package:flutter/physics.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart'
    show GlassBackdropGroup, GlassQuality;
import 'package:material_ui/material_ui.dart';

import 'glass_mode.dart';
import 'hyoshi_glass_surface.dart';
import 'liquid_backdrop.dart';

/// The iOS 27 switch: a wide oval thumb that stays white at rest and turns
/// into a clear lens while a finger holds or drags it.
class HyoshiGlassSwitch extends StatefulWidget {
  const HyoshiGlassSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  State<HyoshiGlassSwitch> createState() => _HyoshiGlassSwitchState();
}

/// The thumb, its lift and its release, at the pace of the system's Apple-style
/// springs. A drag carries the finger's velocity into the settle.
final SpringDescription _fastSpring = SpringDescription.withDurationAndBounce(
  duration: const Duration(milliseconds: 250),
);
final SpringDescription _effectsFastSpring =
    SpringDescription.withDurationAndBounce(
      duration: const Duration(milliseconds: 150),
    );
final SpringDescription _snappySpring = SpringDescription.withDurationAndBounce(
  duration: const Duration(milliseconds: 350),
  bounce: 0.15,
);

class _HyoshiGlassSwitchState extends State<HyoshiGlassSwitch>
    with TickerProviderStateMixin {
  /// How far the thumb travels, from off to on.
  static const double _travel = 22;

  /// The held lens at iOS 27's size: 58 x 38.33 around the 37 x 24 thumb.
  static const double _heldWidthGrowth = 21;
  static const double _heldHeightGrowth = 43 / 3;

  /// The iOS 27 switch lens bends more than the selection lens.
  static const double _heldRefractiveIndex = 1.38;

  /// A tap lifts its finger before this, and keeps the thumb white.
  static const _liftDelay = Duration(milliseconds: 200);
  Timer? _lift;

  double? _dragPosition;
  bool _dragCancelled = false;

  /// The thumb, from off (0) to on (1). A drag places it under the finger;
  /// otherwise the snappy spring carries it to rest, starting from the
  /// finger's velocity on release and from its own velocity when a new
  /// value interrupts it.
  late final AnimationController _thumb = AnimationController.unbounded(
    vsync: this,
    value: widget.value ? 1 : 0,
  );

  /// The side the thumb is moving to, or null after a drag placed it.
  late double? _thumbTarget = _thumb.value;

  /// The finger's velocity, in thumb travels a second, for the next move.
  double? _releaseVelocity;

  /// How far a held thumb has turned to glass.
  late final AnimationController _press = AnimationController.unbounded(
    vsync: this,
  );

  @override
  void didUpdateWidget(HyoshiGlassSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onChanged == null) {
      _lift?.cancel();
      if (_press.value != 0) _press.value = 0;
    }
  }

  @override
  void dispose() {
    _lift?.cancel();
    _thumb.dispose();
    _press.dispose();
    super.dispose();
  }

  /// The lens lifts within about 120 ms and settles more slowly, as on iOS 27.
  void _hold(bool held) {
    _lift?.cancel();
    if (!held && _press.value == 0 && !_press.isAnimating) return;
    _press.animateWith(
      SpringSimulation(
        held ? _effectsFastSpring : _fastSpring,
        _press.value,
        held ? 1 : 0,
        _press.velocity,
        snapToEnd: true,
      ),
    );
  }

  /// Sends the thumb to the current value's side unless a drag holds it.
  /// Runs during build, after the parent has applied a new value, so a
  /// released thumb never heads for the old side first.
  void _followValue() {
    if (_dragPosition != null) return;
    final target = widget.value ? 1.0 : 0.0;
    final velocity = _releaseVelocity;
    _releaseVelocity = null;
    if (MediaQuery.disableAnimationsOf(context)) {
      _thumbTarget = target;
      if (_thumb.value != target) _thumb.value = target;
      return;
    }
    if (target == _thumbTarget && velocity == null) return;
    _thumbTarget = target;
    _thumb.animateWith(
      SpringSimulation(
        _snappySpring,
        _thumb.value,
        target,
        velocity ?? _thumb.velocity,
        snapToEnd: true,
      ),
    );
  }

  void _place(double position) {
    final wasOn = (_dragPosition ?? (widget.value ? 1.0 : 0.0)) >= 0.5;
    _dragPosition = position;
    _thumbTarget = null;
    _thumb.value = position;
    if ((position >= 0.5) != wasOn) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Only the liquid style on a device that draws shader lenses reads glass.
    final lens =
        widget.onChanged != null &&
        HyoshiGlassMode.of(context) &&
        HyoshiGlassSurface.shaderFiltersSupported &&
        !MediaQuery.disableAnimationsOf(context) &&
        !MediaQuery.highContrastOf(context);
    return _build(context, lens: lens);
  }

  /// The thumb as a clear lens, grown around its resting center.
  Widget _heldThumb(double held) {
    final height = 24 + _heldHeightGrowth * held;
    final radius = BorderRadius.circular(height / 2);
    return SizedBox(
      width: 37,
      height: 24,
      child: OverflowBox(
        minWidth: 37 + _heldWidthGrowth * held,
        maxWidth: 37 + _heldWidthGrowth * held,
        minHeight: height,
        maxHeight: height,
        // A held lens lies over the track and reads it, even inside a group.
        child: GlassBackdropGroup(
          enabled: false,
          child: HyoshiLiquidBackdrop(
            borderRadius: radius,
            interaction: true,
            progress: held,
            quality: GlassQuality.premium,
            refractiveIndex: 1 + (_heldRefractiveIndex - 1) * held,
            pinch: 1 - (1 - held) * (1 - held),
            // The white thumb fills the growing lens and fades as it lifts.
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(
                  alpha: (1 - held * 1.4).clamp(0.0, 1.0),
                ),
                borderRadius: radius,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _build(BuildContext context, {required bool lens}) {
    final value = widget.value;
    final onChanged = widget.onChanged;
    const active = Color(0xFF34C759);
    final enabled = onChanged != null;
    final fade = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150);
    // iOS's translucent gray track, dark enough to keep the white thumb clear.
    final inactive = Theme.of(context).colorScheme.brightness == Brightness.dark
        ? const Color(0xFF39393D)
        : const Color(0xFF8E8E93);
    _followValue();

    final position = _dragPosition ?? (value ? 1.0 : 0.0);
    final control = AnimatedContainer(
      duration: fade,
      curve: Curves.easeOutCubic,
      width: 63,
      height: 28,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: position >= 0.5 ? active : inactive,
        borderRadius: BorderRadius.circular(14),
      ),
      child: AnimatedBuilder(
        animation: _thumb,
        // The thumb stays inside the track when the spring runs past a side.
        builder: (context, child) => Align(
          alignment: AlignmentDirectional(
            -1 + _thumb.value.clamp(0.0, 1.0) * 2,
            0,
          ),
          child: child,
        ),
        child: AnimatedBuilder(
          animation: _press,
          builder: (context, child) {
            final held = lens ? _press.value.clamp(0.0, 1.0) : 0.0;
            return held > 0 ? _heldThumb(held) : child!;
          },
          child: Container(
            width: 37,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );

    return Listener(
      onPointerDown: (_) => _dragCancelled = false,
      onPointerUp: (_) => _hold(false),
      onPointerCancel: (_) {
        _dragCancelled = true;
        _hold(false);
      },
      child: Semantics(
        label: widget.semanticLabel,
        toggled: value,
        enabled: enabled,
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: enabled ? () => onChanged(!value) : null,
              borderRadius: BorderRadius.circular(22),
              // InkWell supplies keyboard and accessible activation. The
              // thumb uses only paint/layout, even on a page of switches.
              child: ExcludeSemantics(
                child: GestureDetector(
                  // The thumb turns to glass under a finger that rests on it
                  // or drags it. A tap would only blink it clear mid-move.
                  onHorizontalDragDown: enabled && lens
                      ? (_) {
                          _lift?.cancel();
                          _lift = Timer(_liftDelay, () => _hold(true));
                        }
                      : null,
                  // A drag picks the thumb up where it is, also mid-move.
                  onHorizontalDragStart: enabled
                      ? (_) {
                          if (lens) _hold(true);
                          _place(_thumb.value.clamp(0.0, 1.0));
                        }
                      : null,
                  onHorizontalDragUpdate: enabled
                      ? (event) {
                          final direction =
                              Directionality.of(context) == TextDirection.rtl
                              ? -1.0
                              : 1.0;
                          _place(
                            ((_dragPosition ?? (value ? 1 : 0)) +
                                    event.delta.dx * direction / _travel)
                                .clamp(0.0, 1.0),
                          );
                        }
                      : null,
                  onHorizontalDragEnd: enabled
                      ? (details) {
                          final next =
                              (_dragPosition ?? (value ? 1 : 0)) >= 0.5;
                          final direction =
                              Directionality.of(context) == TextDirection.rtl
                              ? -1.0
                              : 1.0;
                          setState(() {
                            _dragPosition = null;
                            // The thumb leaves the finger at its speed.
                            _releaseVelocity =
                                (details.primaryVelocity ?? 0) *
                                direction /
                                _travel;
                          });
                          _hold(false);
                          if (!_dragCancelled && next != value) onChanged(next);
                        }
                      : null,
                  onHorizontalDragCancel: enabled
                      ? () {
                          setState(() => _dragPosition = null);
                          _hold(false);
                        }
                      : null,
                  child: SizedBox(
                    width: 71,
                    height: 44,
                    child: Center(child: control),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
