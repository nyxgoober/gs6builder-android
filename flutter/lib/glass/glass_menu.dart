// SPDX-License-Identifier: LGPL-3.0-only
//
// Derived from lib/widgets/mornye_context_menu.dart in Mornye
// (https://github.com/mornyeapp/mornye), Copyright 2026 zarzet, licensed under
// the GNU Lesser General Public License, version 3 only.
//
// Modified for Hyoshi (December 2026): cut down to the pouring glass menu
// (no held previews, desktop menu, toolbar drop-return or quick actions); the
// app motion presets replaced by local springs; the panel drawn with
// HyoshiGlassPanel; the rows rewritten.
//
// This file stays under the LGPL-3.0. Hyoshi as a whole is distributed under
// the AGPL-3.0. See docs/THIRD_PARTY.md and third_party/mornye/.

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'glass_panel.dart';

/// A spring read as a curve over the time it takes to settle.
class _SpringCurve extends Curve {
  _SpringCurve(int milliseconds, [double bounce = 0])
    : _spring = SpringSimulation(
        SpringDescription.withDurationAndBounce(
          duration: Duration(milliseconds: milliseconds),
          bounce: bounce,
        ),
        0,
        1,
        0,
        snapToEnd: true,
      ) {
    var seconds = 0.0;
    while (seconds < 3 && !_spring.isDone(seconds)) {
      seconds += 1 / 120;
    }
    duration = Duration(microseconds: (seconds * 1e6).round());
  }

  final SpringSimulation _spring;
  late final Duration duration;

  @override
  double transformInternal(double t) =>
      _spring.x(t * duration.inMicroseconds / 1e6);
}

final _SpringCurve _morph = _SpringCurve(480, 0.22);
final _SpringCurve _fast = _SpringCurve(250);
final _SpringCurve _effectsFast = _SpringCurve(150);

/// Fraction of the opening flight that width trails height, so the drop
/// elongates vertically before spreading to the menu's width.
const double _widthDelay = 0.08;

/// How far along the opening rows start taking presses.
const double _pressableFrom = 0.38;

/// How far into the closing the glass reaches its control.
const double _returnsAt = 0.5;

const double _menuWidth = 250;

/// Pours a glass menu of [options] out of the control at [context]. Returns
/// the chosen index, or null if dismissed.
Future<int?> showHyoshiGlassMenu({
  required BuildContext context,
  required List<String> options,
  required int selected,
}) {
  final box = context.findRenderObject()! as RenderBox;
  final navigator = Navigator.of(context, rootNavigator: true);
  final overlay = navigator.overlay!.context.findRenderObject()! as RenderBox;
  final anchor = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
  // The drop starts at the row's trailing chevron.
  final origin = overlay.localToGlobal(
    Offset(anchor.right - 26, anchor.center.dy),
  );
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final reduce = MediaQuery.disableAnimationsOf(context);
  return navigator.push<int>(
    _MenuRoute<int>(
      barrierColor: Colors.black.withValues(alpha: 0.12),
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: reduce ? Duration.zero : _morph.duration,
      closeDuration: reduce ? Duration.zero : const Duration(milliseconds: 240),
      // Opacity layers isolate a BackdropFilter from the page behind.
      transitionBuilder: (_, _, _, child) => child,
      pageBuilder: (context, animation, _) {
        final padding = MediaQuery.paddingOf(context);
        final insets = padding.copyWith(
          bottom: math.max(
            padding.bottom,
            MediaQuery.viewInsetsOf(context).bottom,
          ),
        );
        return Semantics(
          scopesRoute: true,
          namesRoute: true,
          label: MaterialLocalizations.of(context).popupMenuLabel,
          explicitChildNodes: true,
          child: CustomSingleChildLayout(
            delegate: _MenuLayout(
              anchor: anchor,
              preferAbove: false,
              maxWidth: _menuWidth,
              textDirection: Directionality.of(context),
              padding: insets,
            ),
            child: _MenuFlight(
              animation: animation,
              anchor: origin,
              dropSize: 0,
              onReturn: null,
              child: themes.wrap(
                _MenuRows(options: options, selected: selected),
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// A dialog route that closes faster than it opens.
class _MenuRoute<T> extends RawDialogRoute<T> {
  _MenuRoute({
    required super.pageBuilder,
    required super.barrierColor,
    required super.barrierLabel,
    required super.transitionBuilder,
    required super.transitionDuration,
    required this._closeDuration,
  });

  final Duration _closeDuration;

  @override
  Duration get reverseTransitionDuration => _closeDuration;
}

class _MenuRows extends StatelessWidget {
  const _MenuRows({required this.options, required this.selected});

  final List<String> options;
  final int selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var i = 0; i < options.length; i++)
            Semantics(
              selected: i == selected,
              button: true,
              child: InkWell(
                onTap: () => Navigator.of(context).pop(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: <Widget>[
                      SizedBox(
                        width: 32,
                        child: i == selected
                            ? Icon(
                                Icons.check,
                                size: 20,
                                color: theme.colorScheme.primary,
                              )
                            : null,
                      ),
                      Expanded(
                        child: Text(
                          options[i],
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: i == selected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    final flight = _MenuFlight.maybeOf(context)!;
    return _LiquidMenuGlass(
      flight: flight,
      glass: (radius, child) => HyoshiGlassPanel(radius: radius, child: child),
      child: rows,
    );
  }
}

/// The route's progress, which the menu's glass follows.
class _MenuFlight extends InheritedWidget {
  const _MenuFlight({
    required this.animation,
    required this.anchor,
    required this.dropSize,
    required this.onReturn,
    required super.child,
  });

  final Animation<double> animation;

  /// Center of the control the menu pours out of, in global coordinates.
  final Offset? anchor;

  /// Where on its own box the glass grows from when there is no [anchor].
  final Alignment growFrom = Alignment.center;

  /// Whether the glass is its full width from the start and only runs
  /// down, as a menu under a held item's card does.
  final bool unrolls = false;

  /// Side of the round drop the glass starts and ends as; zero for none.
  final double dropSize;

  /// Called once as the closing glass reaches its control.
  final VoidCallback? onReturn;

  static _MenuFlight? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_MenuFlight>();

  @override
  bool updateShouldNotify(_MenuFlight oldWidget) =>
      animation != oldWidget.animation ||
      anchor != oldWidget.anchor ||
      growFrom != oldWidget.growFrom ||
      unrolls != oldWidget.unrolls ||
      dropSize != oldWidget.dropSize;
}

/// One axis of the Liquid Glass opening on the glass morph spring,
/// delayed by [delay] (a fraction of the flight).
double _pour(double progress, double delay) {
  final t = delay <= 0
      ? progress.clamp(0.0, 1.0)
      : ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);
  return _morph.transform(t);
}

/// Sizes shared by the two render objects of a morphing menu.
class _MenuGeometry {
  /// What the menu's content asks for, and so the glass at rest.
  BoxConstraints constraints = const BoxConstraints();
  Size resting = Size.zero;

  /// Top left of the glass inside the resting box, changing with the morph.
  Offset position = Offset.zero;
}

/// Pours the glass out of its control like water: a drop at the control runs
/// down into a tall oval, then spreads to the menu's width and settles with a
/// subtle Liquid Glass spring overshoot. The panel really changes size, so its
/// lens, rim and corners stay true on every frame, while the rows wait in place
/// and fade up inside.
class _LiquidMenuGlass extends StatefulWidget {
  const _LiquidMenuGlass({
    required this.flight,
    required this.glass,
    required this.child,
  });

  final _MenuFlight flight;
  final Widget Function(double radius, Widget child) glass;
  final Widget child;

  @override
  State<_LiquidMenuGlass> createState() => _LiquidMenuGlassState();
}

class _LiquidMenuGlassState extends State<_LiquidMenuGlass> {
  static const double _restingRadius = 28;

  final _geometry = _MenuGeometry();
  double? _closingFrom;
  double _closingWidth = 1;
  double _closingHeight = 1;
  bool _returned = false;

  @override
  void initState() {
    super.initState();
    widget.flight.animation
      ..addStatusListener(_onStatus)
      ..addListener(_onTick);
  }

  @override
  void didUpdateWidget(_LiquidMenuGlass oldWidget) {
    super.didUpdateWidget(oldWidget);
    final animation = widget.flight.animation;
    if (animation == oldWidget.flight.animation) return;
    oldWidget.flight.animation
      ..removeStatusListener(_onStatus)
      ..removeListener(_onTick);
    animation
      ..addStatusListener(_onStatus)
      ..addListener(_onTick);
  }

  @override
  void dispose() {
    widget.flight.animation
      ..removeStatusListener(_onStatus)
      ..removeListener(_onTick);
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.reverse) return;
    // Closes from wherever the opening had reached.
    final progress = widget.flight.animation.value;
    _closingFrom = progress;
    _closingHeight = _pour(progress, 0);
    _closingWidth = _pour(progress, _widthDelay);
  }

  /// Tells the control once that the closing glass has reached it. A tick is
  /// outside the build, so the control may start its own motion from here.
  void _onTick() {
    final from = _closingFrom;
    if (_returned || from == null || from <= 0) return;
    if (1 - widget.flight.animation.value / from < _returnsAt) return;
    _returned = true;
    widget.flight.onReturn?.call();
  }

  @override
  Widget build(BuildContext context) {
    final animation = widget.flight.animation;
    final dropSize = widget.flight.dropSize;
    final unrolls = widget.flight.unrolls;
    final closeCurve = _fast;
    final fadeCurve = _effectsFast;
    return AnimatedBuilder(
      animation: animation,
      child: RepaintBoundary(child: widget.child),
      builder: (context, content) {
        final from = _closingFrom;
        final double width;
        final double height;
        final double fade;
        if (from != null && from > 0) {
          final closing = 1 - (animation.value / from).clamp(0.0, 1.0);
          // Drawn back into the control on Apple's fast spring, width first.
          width = unrolls
              ? 1
              : _closingWidth *
                    (1 -
                        closeCurve.transform((closing * 1.15).clamp(0.0, 1.0)));
          height = _closingHeight * (1 - closeCurve.transform(closing));
          fade = 1 - const Interval(0, 0.45).transform(closing);
        } else {
          final progress = animation.value;
          width = unrolls ? 1 : _pour(progress, _widthDelay);
          height = _pour(progress, 0);
          fade = Interval(0.14, 0.46, curve: fadeCurve).transform(progress);
        }
        final resting = _geometry.resting;
        final shortest = math.min(
          lerpDouble(dropSize, resting.width, width)!,
          lerpDouble(dropSize, resting.height, height)!,
        );
        // A drop is round; the corners tighten as it spreads.
        final radius = math.min(
          shortest / 2,
          lerpDouble(
            shortest / 2,
            _restingRadius,
            Curves.easeInCubic.transform(width.clamp(0.0, 1.0)),
          )!,
        );
        return IgnorePointer(
          ignoring:
              animation.value < _pressableFrom ||
              animation.status == AnimationStatus.reverse,
          // With no drop the glass ends as nothing: laid out, not painted.
          // It keeps its size: a menu placed by its height must not move
          // once the glass shows. Before the first layout there is no size
          // to go by, and with reduced motion no later frame, so the
          // progress decides.
          child: Visibility(
            visible:
                dropSize != 0 ||
                (resting.isEmpty ? math.min(width, height) > 0 : shortest >= 1),
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: _MenuFrame(
              geometry: _geometry,
              anchor: widget.flight.anchor,
              growFrom: widget.flight.growFrom,
              width: width,
              height: height,
              dropSize: dropSize,
              child: widget.glass(
                radius,
                _MenuContent(
                  geometry: _geometry,
                  width: width,
                  height: height,
                  dropSize: dropSize,
                  child: Opacity(opacity: fade, child: content),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Takes the menu's resting space and places the glass inside it.
class _MenuFrame extends SingleChildRenderObjectWidget {
  const _MenuFrame({
    required this.geometry,
    required this.anchor,
    required this.growFrom,
    required this.width,
    required this.height,
    required this.dropSize,
    required super.child,
  });

  final _MenuGeometry geometry;
  final Offset? anchor;
  final Alignment growFrom;
  final double width;
  final double height;
  final double dropSize;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMenuFrame(
    geometry,
    anchor: anchor,
    growFrom: growFrom,
    widthProgress: width,
    heightProgress: height,
    dropSize: dropSize,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderMenuFrame renderObject) {
    if (renderObject.anchor == anchor &&
        renderObject.growFrom == growFrom &&
        renderObject.widthProgress == width &&
        renderObject.heightProgress == height &&
        renderObject.dropSize == dropSize) {
      return;
    }
    renderObject
      ..anchor = anchor
      ..growFrom = growFrom
      ..widthProgress = width
      ..heightProgress = height
      ..dropSize = dropSize
      ..markNeedsPaint();
  }
}

class _RenderMenuFrame extends RenderProxyBox {
  _RenderMenuFrame(
    this.geometry, {
    required this.anchor,
    required this.growFrom,
    required this.widthProgress,
    required this.heightProgress,
    required this.dropSize,
  });

  final _MenuGeometry geometry;
  Offset? anchor;
  Alignment growFrom;
  double widthProgress;
  double heightProgress;
  double dropSize;

  @override
  void performLayout() {
    geometry.constraints = constraints;
    final content = child!;
    // Unbounded: the glass takes its size from [_RenderMenuContent].
    content.layout(const BoxConstraints(), parentUsesSize: true);
    size = constraints.constrain(Size.copy(geometry.resting));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final origin = anchor == null
        ? growFrom.alongSize(size)
        : globalToLocal(anchor!);
    final drop = origin - Offset(dropSize, dropSize) / 2;
    geometry.position = Offset(
      drop.dx * (1 - widthProgress),
      drop.dy * (1 - heightProgress),
    );
    context.paintChild(child!, offset + geometry.position);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.translateByDouble(
      geometry.position.dx,
      geometry.position.dy,
      0,
      1,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: geometry.position,
        position: position,
        hitTest: (result, transformed) =>
            child!.hitTest(result, position: transformed),
      );
}

/// Lays the rows out at their resting size inside the morphing glass, and
/// holds them still on screen as the glass moves around them.
class _MenuContent extends SingleChildRenderObjectWidget {
  const _MenuContent({
    required this.geometry,
    required this.width,
    required this.height,
    required this.dropSize,
    required super.child,
  });

  final _MenuGeometry geometry;
  final double width;
  final double height;
  final double dropSize;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMenuContent(
    geometry,
    widthProgress: width,
    heightProgress: height,
    dropSize: dropSize,
  );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMenuContent renderObject,
  ) {
    if (renderObject.widthProgress == width &&
        renderObject.heightProgress == height &&
        renderObject.dropSize == dropSize) {
      return;
    }
    renderObject
      ..widthProgress = width
      ..heightProgress = height
      ..dropSize = dropSize
      ..markNeedsLayout();
  }
}

class _RenderMenuContent extends RenderProxyBox {
  _RenderMenuContent(
    this.geometry, {
    required this.widthProgress,
    required this.heightProgress,
    required this.dropSize,
  });

  final _MenuGeometry geometry;
  double widthProgress;
  double heightProgress;
  double dropSize;

  @override
  void performLayout() {
    final content = child!;
    content.layout(geometry.constraints, parentUsesSize: true);
    final resting = content.size;
    geometry.resting = resting;
    size = Size(
      math.max(lerpDouble(dropSize, resting.width, widthProgress)!, 0),
      math.max(lerpDouble(dropSize, resting.height, heightProgress)!, 0),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    context.paintChild(child!, offset - geometry.position);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.translateByDouble(
      -geometry.position.dx,
      -geometry.position.dy,
      0,
      1,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: -geometry.position,
        position: position,
        hitTest: (result, transformed) =>
            child!.hitTest(result, position: transformed),
      );
}

class _MenuLayout extends SingleChildLayoutDelegate {
  const _MenuLayout({
    required this.anchor,
    required this.padding,
    required this.preferAbove,
    required this.maxWidth,
    required this.textDirection,
  });

  final Rect? anchor;
  final EdgeInsets padding;
  final bool preferAbove;
  final double maxWidth;
  final TextDirection textDirection;
  static const double _margin = 16;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final width = math.min(
      maxWidth,
      math.max(0.0, constraints.maxWidth - padding.horizontal - _margin * 2),
    );
    var height = math.max(
      0.0,
      constraints.maxHeight - padding.vertical - _margin * 2,
    );
    final above = (anchor?.top ?? 0) - padding.top - _margin - 8;
    if (preferAbove && above >= 160) height = math.min(height, above);
    return BoxConstraints(minWidth: width, maxWidth: width, maxHeight: height);
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final left = padding.left + _margin;
    final top = padding.top + _margin;
    final right = math.max(
      left,
      size.width - padding.right - _margin - childSize.width,
    );
    final bottom = math.max(
      top,
      size.height - padding.bottom - _margin - childSize.height,
    );
    final x = anchor == null
        ? (size.width - childSize.width) / 2
        : textDirection == TextDirection.rtl
        ? anchor!.left
        : anchor!.right - childSize.width;
    var y = size.height * 0.18;
    if (anchor != null) {
      final above = anchor!.top - childSize.height - 8;
      final below = anchor!.bottom + 8;
      if (preferAbove) {
        y = above >= top
            ? above
            : below <= bottom
            ? below
            : top;
      } else {
        y = below <= bottom
            ? below
            : above >= top
            ? above
            : bottom;
      }
    }
    return Offset(x.clamp(left, right), y.clamp(top, bottom));
  }

  @override
  bool shouldRelayout(_MenuLayout oldDelegate) =>
      anchor != oldDelegate.anchor ||
      padding != oldDelegate.padding ||
      maxWidth != oldDelegate.maxWidth ||
      preferAbove != oldDelegate.preferAbove ||
      textDirection != oldDelegate.textDirection;
}
