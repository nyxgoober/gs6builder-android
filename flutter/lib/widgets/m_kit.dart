import 'dart:io' show File, FileSystemException;
import 'dart:ui' show lerpDouble;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';

// Building blocks for the Material look: grouped rows in rounded cards, tonal
// buttons, big collapsing page titles. They mirror MaterialKit.kt.

// ---- haptics --------------------------------------------------------------

/// Gives every row, button and switch below it the controller's debounced
/// tick. Installed above the Navigator so sheets and dialogs get it too.
class HapticsScope extends InheritedWidget {
  const HapticsScope({super.key, required this.tick, required super.child});

  final VoidCallback tick;

  static VoidCallback of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HapticsScope>()?.tick ?? () {};

  @override
  bool updateShouldNotify(HapticsScope oldWidget) => tick != oldWidget.tick;
}

// ---- page with a big collapsing title -------------------------------------

/// One page: a large title that shrinks as the content scrolls, then rows.
/// [bottomPad] keeps the last row clear of whatever floats over the bottom.
class MPage extends StatelessWidget {
  const MPage({
    super.key,
    required this.title,
    required this.scroll,
    required this.bottomPad,
    required this.children,
    this.onBack,
  }) : sliver = null;

  /// A page whose content is one lazy sliver, for lists too long to build all
  /// at once. Use this instead of [children] for pages with many rows.
  const MPage.sliver({
    super.key,
    required this.title,
    required this.scroll,
    required this.bottomPad,
    required this.sliver,
    this.onBack,
  }) : children = const <Widget>[];

  /// Set on pushed pages to show a back button above the title.
  final VoidCallback? onBack;

  final String title;
  final ScrollController scroll;
  final double bottomPad;
  final List<Widget> children;

  /// The page's content when it is a single lazy sliver. Takes precedence over
  /// [children].
  final Widget? sliver;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final top = MediaQuery.paddingOf(context).top;
    return CustomScrollView(
      controller: scroll,
      slivers: <Widget>[
        SliverPersistentHeader(
          pinned: true,
          delegate: _LargeTitleDelegate(
            title: title,
            topInset: top,
            onBack: onBack,
            // Over a background the header paints nothing, and the rows are
            // clipped at its lower edge instead.
            background: HyoshiGlassMode.backdropOf(context)
                ? Colors.transparent
                : scheme.surface,
            scrolled: HyoshiGlassMode.backdropOf(context)
                ? Colors.transparent
                : scheme.surfaceContainer,
            textColor: scheme.onSurface,
          ),
        ),
        _SliverClipUnderHeader(
          sliver: SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPad),
            sliver:
                sliver ??
                SliverList.separated(
                  itemCount: children.length,
                  itemBuilder: (context, index) => children[index],
                  separatorBuilder: (_, _) => const SizedBox(height: 20),
                ),
          ),
        ),
      ],
    );
  }
}

/// Stops a sliver painting underneath the pinned header above it, so the
/// header can be see-through. A hard rectangular clip: no blur, no layer mask.
class _SliverClipUnderHeader extends SingleChildRenderObjectWidget {
  const _SliverClipUnderHeader({required Widget sliver}) : super(child: sliver);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSliverClipUnderHeader();
}

class _RenderSliverClipUnderHeader extends RenderProxySliver {
  final LayerHandle<ClipRectLayer> _clip = LayerHandle<ClipRectLayer>();

  @override
  void paint(PaintingContext context, Offset offset) {
    final top = constraints.overlap;
    if (top <= 0 || !(geometry?.visible ?? false)) {
      _clip.layer = null;
      super.paint(context, offset);
      return;
    }
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Rect.fromLTWH(
        0,
        top,
        constraints.crossAxisExtent,
        constraints.viewportMainAxisExtent,
      ),
      super.paint,
      oldLayer: _clip.layer,
    );
  }

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }
}

class _LargeTitleDelegate extends SliverPersistentHeaderDelegate {
  _LargeTitleDelegate({
    required this.title,
    required this.topInset,
    required this.background,
    required this.scrolled,
    required this.textColor,
    this.onBack,
  });

  final VoidCallback? onBack;
  final String title;
  final double topInset;
  final Color background;
  final Color scrolled;
  final Color textColor;

  static const double _expandedHeight = 172;
  static const double _collapsedHeight = 64;
  static const double _expandedSize = 46;
  static const double _collapsedSize = 22;
  static const double _expandedLine = 52;
  static const double _collapsedLine = 28;

  @override
  double get maxExtent => topInset + _expandedHeight;

  @override
  double get minExtent => topInset + _collapsedHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final t = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final size = lerpDouble(_expandedSize, _collapsedSize, t)!;
    final line = lerpDouble(_expandedLine, _collapsedLine, t)!;
    final header = ColoredBox(
      color: Color.lerp(background, scrolled, t)!,
      child: Padding(
        padding: EdgeInsets.only(
          top: topInset,
          left: onBack == null ? 16 : lerpDouble(16, 60, t)!,
          right: 16,
          bottom: 18,
        ),
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: size,
              height: line / size,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ),
      ),
    );
    if (onBack == null) return header;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        header,
        Positioned(
          left: 4,
          top: topInset + 8,
          child: Material(
            type: MaterialType.transparency,
            child: BackButton(onPressed: onBack),
          ),
        ),
      ],
    );
  }

  @override
  bool shouldRebuild(_LargeTitleDelegate old) =>
      title != old.title ||
      onBack != old.onBack ||
      topInset != old.topInset ||
      background != old.background ||
      scrolled != old.scrolled ||
      textColor != old.textColor;
}

// ---- grouped sections ------------------------------------------------------

/// A small coloured title over a group of rows that are separate cards with
/// tiny gaps and big outer corners.
///
/// Rows that appear fade, slide and grow in. Rows that disappear fade, slide
/// and shrink out, while the rows around them slide into place and re-round
/// their corners.
///
/// Rows are matched across rebuilds by their [Widget.key]. Give a row a key
/// whenever rows can come and go in the middle of the list. A row without one
/// is keyed by its type plus how many unkeyed rows of that type precede it,
/// which is only stable if the unkeyed rows themselves never come and go.
class MSection extends StatefulWidget {
  const MSection({super.key, required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  State<MSection> createState() => _MSectionState();
}

/// Corner radii and the gap above a row. Animated when neighbours change.
class _Shape {
  const _Shape({required this.top, required this.bottom, required this.gap});

  final double top;
  final double bottom;
  final double gap;

  static _Shape lerp(_Shape a, _Shape b, double t) => _Shape(
    top: lerpDouble(a.top, b.top, t)!,
    bottom: lerpDouble(a.bottom, b.bottom, t)!,
    gap: lerpDouble(a.gap, b.gap, t)!,
  );
}

class _ShapeTween extends Tween<_Shape> {
  _ShapeTween({super.end});

  @override
  _Shape lerp(double t) => _Shape.lerp(begin!, end!, t);
}

class _Row {
  _Row(this.key, this.child, {required this.enter});

  final Key key;
  Widget child;

  /// Whether to play the enter animation when first built.
  final bool enter;

  /// True while the row plays its exit animation, until it is dropped.
  bool exiting = false;

  /// The row that sat directly before this one when it started leaving, so it
  /// stays in the same place while it fades out.
  Key? anchor;

  _Shape shape = const _Shape(top: 28, bottom: 28, gap: 0);
}

class _MSectionState extends State<MSection> {
  /// False for the first frame so the rows that are there from the start
  /// don't all animate in when the page opens.
  bool _animate = false;

  late List<_Row> _rows;

  static List<(Key, Widget)> _keyed(List<Widget> rows) {
    final seen = <Type, int>{};
    return <(Key, Widget)>[
      for (final r in rows)
        (
          r.key ??
              ValueKey<String>(
                '${r.runtimeType}#${seen[r.runtimeType] = (seen[r.runtimeType] ?? -1) + 1}',
              ),
          r,
        ),
    ];
  }

  @override
  void initState() {
    super.initState();
    _rows = <_Row>[
      for (final (k, w) in _keyed(widget.rows)) _Row(k, w, enter: false),
    ];
    _layout();
    WidgetsBinding.instance.addPostFrameCallback((_) => _animate = true);
  }

  @override
  void didUpdateWidget(MSection old) {
    super.didUpdateWidget(old);
    _sync();
  }

  /// Merges the new rows into the current list. Rows that are gone are kept,
  /// marked as exiting, at the spot they used to be in.
  void _sync() {
    final incoming = _keyed(widget.rows);
    final incomingKeys = <Key>{for (final (k, _) in incoming) k};
    final byKey = <Key, _Row>{for (final r in _rows) r.key: r};

    Key? previous;
    for (final r in _rows) {
      if (!incomingKeys.contains(r.key) && !r.exiting) {
        r.exiting = true;
        r.anchor = previous;
      }
      previous = r.key;
    }

    final live = <_Row>[];
    for (final (k, w) in incoming) {
      final r = byKey[k] ?? _Row(k, w, enter: _animate);
      r.child = w;
      r.exiting = false; // also revives a row that was on its way out
      live.add(r);
    }

    final leavingAfter = <Key?, List<_Row>>{};
    for (final r in _rows) {
      if (r.exiting) (leavingAfter[r.anchor] ??= <_Row>[]).add(r);
    }
    final merged = <_Row>[];
    void emitLeaving(Key? after) {
      for (final r in leavingAfter[after] ?? const <_Row>[]) {
        merged.add(r);
        emitLeaving(r.key);
      }
    }

    emitLeaving(null);
    for (final r in live) {
      merged.add(r);
      emitLeaving(r.key);
    }
    _rows = merged;
    _layout();
  }

  /// Rounds the first and last row that is staying. Leaving rows keep the
  /// shape they had.
  void _layout() {
    final live = <_Row>[
      for (final r in _rows)
        if (!r.exiting) r,
    ];
    for (var i = 0; i < live.length; i++) {
      live[i].shape = _Shape(
        top: i == 0 ? 28 : 6,
        bottom: i == live.length - 1 ? 28 : 6,
        gap: i == 0 ? 0 : 2,
      );
    }
  }

  void _dropped(_Row row) {
    if (!mounted || !row.exiting || !_rows.contains(row)) return;
    setState(() {
      for (final r in _rows) {
        if (r.anchor == row.key) r.anchor = row.anchor;
      }
      _rows.remove(row);
    });
  }

  /// A row of the liquid-glass layout: no card of its own, only a hairline
  /// above it. The whole section is one glass panel.
  Widget _liquidRow(_Row r, ColorScheme scheme) {
    return TweenAnimationBuilder<_Shape>(
      tween: _ShapeTween(end: r.shape),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, s, child) => DecoratedBox(
        decoration: BoxDecoration(
          border: s.gap == 0
              ? null
              : Border(
                  top: BorderSide(
                    color: scheme.onSurface.withValues(alpha: 0.10),
                    width: s.gap / 2,
                  ),
                ),
        ),
        child: child,
      ),
      child: r.child,
    );
  }

  Widget _materialRow(_Row r, ColorScheme scheme) {
    return TweenAnimationBuilder<_Shape>(
      tween: _ShapeTween(end: r.shape),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, s, child) => Padding(
        padding: EdgeInsets.only(top: s.gap),
        child: Material(
          color: scheme.surfaceContainer,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(s.top),
              bottom: Radius.circular(s.bottom),
            ),
          ),
          child: child,
        ),
      ),
      child: r.child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final liquid = HyoshiGlassMode.of(context);
    final rows = <Widget>[
      for (final r in _rows)
        _RowAnimation(
          key: r.key,
          enter: r.enter,
          exiting: r.exiting,
          onExited: () => _dropped(r),
          child: liquid ? _liquidRow(r, scheme) : _materialRow(r, scheme),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            widget.title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: scheme.primary,
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (liquid)
          // A translucent panel, not a backdrop read: the page behind is a
          // soft colour wash, so blurring it would cost a full-screen pass
          // per section on every scrolled frame for no visible gain.
          _GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: rows,
            ),
          )
        else
          ...rows,
      ],
    );
  }
}

/// Grows, fades and nudges its child in when it first appears, and plays the
/// same thing backwards when [exiting] turns true, then calls [onExited].
class _RowAnimation extends StatefulWidget {
  const _RowAnimation({
    super.key,
    required this.enter,
    required this.exiting,
    required this.onExited,
    required this.child,
  });

  final bool enter;
  final bool exiting;
  final VoidCallback onExited;
  final Widget child;

  @override
  State<_RowAnimation> createState() => _RowAnimationState();
}

class _RowAnimationState extends State<_RowAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    value: widget.enter ? 0 : 1,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && widget.exiting) {
        widget.onExited();
      }
    });
    if (widget.enter) _controller.forward();
  }

  @override
  void didUpdateWidget(_RowAnimation old) {
    super.didUpdateWidget(old);
    if (widget.exiting != old.exiting) {
      widget.exiting ? _controller.reverse() : _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: widget.exiting,
      child: SizeTransition(
        sizeFactor: _curve,
        alignment: Alignment.topCenter,
        child: FadeTransition(
          opacity: _curve,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -0.08),
              end: Offset.zero,
            ).animate(_curve),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Padded, spaced column for a row that holds several controls.
class MPad extends StatelessWidget {
  const MPad({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: children,
      ),
    );
  }
}

class MHint extends StatelessWidget {
  const MHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

// ---- buttons ---------------------------------------------------------------

/// Filled ([primary]) or tonal button whose corners square off while pressed.
class MButton extends StatelessWidget {
  const MButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.primary = false,
    this.floating = false,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final bool primary;

  /// In the liquid style, true for a button that floats over scrolling
  /// content and so gets real glass. Buttons inside a panel get the cheap
  /// translucent fill.
  final bool floating;

  @override
  Widget build(BuildContext context) {
    final tick = HapticsScope.of(context);
    final style = ButtonStyle(
      shape: WidgetStateProperty.resolveWith<OutlinedBorder>(
        (states) => states.contains(WidgetState.pressed)
            ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))
            : const StadiumBorder(),
      ),
    );
    final handler = onPressed == null
        ? null
        : () {
            tick();
            onPressed!();
          };
    if (HyoshiGlassMode.of(context)) {
      return _GlassButton(
        onPressed: handler,
        primary: primary,
        floating: floating,
        child: child,
      );
    }
    return primary
        ? FilledButton(onPressed: handler, style: style, child: child)
        : FilledButton.tonal(onPressed: handler, style: style, child: child);
  }
}

/// [MButton] in the liquid-glass style: a glass pill that swells under the
/// finger. A primary button is tinted with the theme's primary colour.
class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.onPressed,
    required this.primary,
    required this.floating,
    required this.child,
  });

  final VoidCallback? onPressed;
  final bool primary;
  final bool floating;
  final Widget child;

  static const double _radius = 28;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = onPressed != null;
    final shape = BorderRadius.circular(_radius);
    final ink = primary ? scheme.onPrimary : scheme.onSurface;
    // Disabled buttons dim their own colours. An Opacity around the whole
    // button would draw it into a separate layer, where the glass has no
    // backdrop to refract (and costs an extra pass every frame).
    final foreground = enabled ? ink : scheme.onSurface.withValues(alpha: 0.38);
    final label = InkWell(
      onTap: onPressed,
      borderRadius: shape,
      child: Container(
        alignment: Alignment.center,
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: IconTheme.merge(
          data: IconThemeData(color: foreground),
          child: DefaultTextStyle.merge(
            style: theme.textTheme.labelLarge!.copyWith(color: foreground),
            child: child,
          ),
        ),
      ),
    );
    final filled = primary && enabled;
    final Widget surface = floating
        // Over scrolling content, so there is something to bend.
        ? HyoshiLiquidBackdrop(
            borderRadius: shape,
            tint: filled ? scheme.primary.withValues(alpha: 0.78) : null,
            smoothCorners: false,
            // The shared rim below replaces the material's own.
            outline: false,
            child: label,
          )
        // Inside a panel: a flat translucent fill, no backdrop read.
        : DecoratedBox(
            decoration: BoxDecoration(
              color: filled
                  ? scheme.primary.withValues(alpha: 0.85)
                  : scheme.onSurface.withValues(alpha: enabled ? 0.08 : 0.04),
              borderRadius: shape,
            ),
            child: label,
          );
    return HyoshiGlassPress(
      radius: _radius,
      enabled: enabled,
      child: CustomPaint(
        foregroundPainter: GlassRimPainter(
          radius: _radius,
          brightness: theme.brightness,
          strength: enabled ? 1 : 0.45,
        ),
        child: surface,
      ),
    );
  }
}

/// A translucent fill with no outline, like a grouped settings card. No blur,
/// so it costs nothing extra to scroll.
BoxDecoration _glassDecoration({
  required BorderRadius radius,
  required Color fill,
}) => BoxDecoration(color: fill, borderRadius: radius);

/// The panel behind a section in the liquid style.
class _GlassPanel extends StatelessWidget {
  const _GlassPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(28);
    return DecoratedBox(
      decoration: _glassDecoration(
        radius: radius,
        fill: theme.colorScheme.surfaceContainer.withValues(
          alpha: dark ? 0.88 : 0.92,
        ),
      ),
      child: ClipRRect(borderRadius: radius, child: child),
    );
  }
}

// ---- rows ------------------------------------------------------------------

class _RowTexts extends StatelessWidget {
  const _RowTexts(this.title, this.summary);

  final String title;
  final String? summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(title, style: theme.textTheme.bodyLarge),
        if (summary != null)
          Text(
            summary!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

/// Marks the Neutral scheme: settings rows take their icon colour from the
/// item rather than sharing the theme's primary tint.
class NeutralItemColors extends ThemeExtension<NeutralItemColors> {
  const NeutralItemColors();

  static bool active(BuildContext context) =>
      Theme.of(context).extension<NeutralItemColors>() != null;

  @override
  NeutralItemColors copyWith() => const NeutralItemColors();

  @override
  NeutralItemColors lerp(ThemeExtension<NeutralItemColors>? other, double t) =>
      this;
}

/// One distinct hue per settings item, so the icons don't keep repeating the
/// same few colours.
const Map<String, Color> _neutralItemColors = <String, Color>{
  'Interface style': Color(0xFF8E24AA),
  'Dynamic color': Color(0xFF1E88E5),
  'Theme color': Color(0xFF00897B),
  'AMOLED dark': Color(0xFF546E7A),
  'Background': Color(0xFF3949AB),
  'Font': Color(0xFF5E35B1),
  'Liquid glass tab bar': Color(0xFF039BE5),
  'Haptics': Color(0xFF43A047),
  'Copy identifier after compiling': Color(0xFF7CB342),
  'Output folder': Color(0xFFF9A825),
  'Reset output folder': Color(0xFF6D4C41),
  'New project': Color(0xFFF4511E),
  'Check for updates on launch': Color(0xFF00ACC1),
  'Update channel': Color(0xFFD81B60),
  'Check for updates': Color(0xFFE53935),
  'Licenses': Color(0xFF757575),
};

const List<Color> _neutralFallbackColors = <Color>[
  Color(0xFF8E24AA),
  Color(0xFF1E88E5),
  Color(0xFF00897B),
  Color(0xFF546E7A),
  Color(0xFF3949AB),
  Color(0xFF5E35B1),
  Color(0xFF039BE5),
  Color(0xFF43A047),
  Color(0xFF7CB342),
  Color(0xFFF9A825),
  Color(0xFF6D4C41),
  Color(0xFFF4511E),
  Color(0xFF00ACC1),
  Color(0xFFD81B60),
  Color(0xFFE53935),
  Color(0xFF757575),
];

Color _neutralItemColor(String item) =>
    _neutralItemColors[item] ??
    _neutralFallbackColors[item.hashCode.abs() % _neutralFallbackColors.length];

Widget _leadingIcon(BuildContext context, IconData? icon, [String? item]) {
  if (icon == null) return const SizedBox.shrink();
  final neutral = NeutralItemColors.active(context);
  final color = neutral && item != null
      ? _neutralItemColor(item)
      : Theme.of(context).colorScheme.primary;
  return Padding(
    padding: const EdgeInsets.only(right: 16),
    child: Icon(icon, size: 22, color: color),
  );
}

class MSwitchRow extends StatelessWidget {
  const MSwitchRow({
    super.key,
    required this.title,
    this.summary,
    required this.value,
    required this.onChanged,
    this.icon,
  });

  final String title;
  final String? summary;
  final bool value;
  final ValueChanged<bool> onChanged;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tick = HapticsScope.of(context);
    final liquid = HyoshiGlassMode.of(context);
    void toggle() {
      tick();
      onChanged(!value);
    }

    return InkWell(
      onTap: toggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: <Widget>[
            _leadingIcon(context, icon, title),
            Expanded(child: _RowTexts(title, summary)),
            const SizedBox(width: 16),
            liquid
                ? HyoshiGlassSwitch(
                    value: value,
                    onChanged: (v) {
                      tick();
                      onChanged(v);
                    },
                  )
                // In the Material style the whole row is the tap target and
                // the switch only displays state.
                : IgnorePointer(
                    child: Switch(value: value, onChanged: (_) {}),
                  ),
          ],
        ),
      ),
    );
  }
}

/// A settings slider: the liquid-glass slider with a thumb that lifts into a
/// lens in the liquid style, the plain Material slider otherwise.
class MSlider extends StatelessWidget {
  const MSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.label,
    this.semanticFormatterCallback,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;
  final double min;
  final double max;
  final int? divisions;
  final String? label;
  final SemanticFormatterCallback? semanticFormatterCallback;

  @override
  Widget build(BuildContext context) {
    if (HyoshiGlassMode.of(context)) {
      return HyoshiGlassSlider(
        value: value,
        onChanged: onChanged,
        onChangeEnd: onChangeEnd,
        min: min,
        max: max,
        divisions: divisions,
        label: label,
        semanticFormatterCallback: semanticFormatterCallback,
      );
    }
    return Slider(
      value: value,
      onChanged: onChanged,
      onChangeEnd: onChangeEnd,
      min: min,
      max: max,
      divisions: divisions,
      label: label,
      semanticFormatterCallback: semanticFormatterCallback,
    );
  }
}

/// A settings row with an optional leading icon and a chevron at the end.
class MArrowRow extends StatelessWidget {
  const MArrowRow({
    super.key,
    required this.title,
    this.summary,
    required this.onTap,
    this.icon,
  });

  final String title;
  final String? summary;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tick = HapticsScope.of(context);
    return InkWell(
      onTap: () {
        tick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: <Widget>[
            _leadingIcon(context, icon, title),
            Expanded(child: _RowTexts(title, summary)),
            const SizedBox(width: 16),
            Icon(
              Icons.chevron_right,
              size: 20,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// Row that opens a menu of [options]; the current one is shown as the summary.
class MDropdownRow extends StatelessWidget {
  const MDropdownRow({
    super.key,
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelect,
    this.icon,
  });

  final String title;
  final List<String> options;
  final int selected;
  final ValueChanged<int> onSelect;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tick = HapticsScope.of(context);
    final current = selected >= 0 && selected < options.length
        ? options[selected]
        : '';
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: <Widget>[
          _leadingIcon(context, icon, title),
          Expanded(child: _RowTexts(title, current)),
          const SizedBox(width: 16),
          Icon(Icons.expand_more, size: 20, color: scheme.onSurfaceVariant),
        ],
      ),
    );
    if (HyoshiGlassMode.of(context)) {
      return Builder(
        builder: (rowContext) => InkWell(
          onTap: () async {
            tick();
            final index = await showHyoshiGlassMenu(
              context: rowContext,
              options: options,
              selected: selected,
            );
            if (index == null || !rowContext.mounted) return;
            tick();
            onSelect(index);
          },
          child: row,
        ),
      );
    }
    return PopupMenuButton<int>(
      tooltip: '',
      position: PopupMenuPosition.under,
      onOpened: tick,
      onSelected: (index) {
        tick();
        onSelect(index);
      },
      itemBuilder: (context) => <PopupMenuEntry<int>>[
        for (var i = 0; i < options.length; i++)
          PopupMenuItem<int>(
            value: i,
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 24,
                  child: i == selected
                      ? Icon(Icons.check, size: 18, color: scheme.primary)
                      : null,
                ),
                const SizedBox(width: 8),
                Flexible(child: Text(options[i])),
              ],
            ),
          ),
      ],
      child: row,
    );
  }
}

/// [MDropdownRow] over a list of strings.
class MChoice extends StatelessWidget {
  const MChoice({
    super.key,
    required this.title,
    required this.value,
    required this.options,
    required this.onSelect,
  });

  final String title;
  final String value;
  final List<String> options;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final index = options.indexOf(value);
    return MDropdownRow(
      title: title,
      options: options,
      selected: index < 0 ? 0 : index,
      onSelect: (i) => onSelect(options[i]),
    );
  }
}

/// The Material-style segmented control, used outside liquid glass.
class MSegmented extends StatelessWidget {
  const MSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final List<String> options;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final tick = HapticsScope.of(context);
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<int>(
        showSelectedIcon: false,
        segments: <ButtonSegment<int>>[
          for (var i = 0; i < options.length; i++)
            ButtonSegment<int>(
              value: i,
              label: Text(options[i], maxLines: 1, overflow: TextOverflow.fade),
            ),
        ],
        selected: <int>{selected},
        onSelectionChanged: (picked) {
          tick();
          onSelect(picked.first);
        },
      ),
    );
  }
}

/// An icon-only segmented control, used outside liquid glass.
class MIconSegmented extends StatelessWidget {
  const MIconSegmented({
    super.key,
    required this.icons,
    required this.tooltips,
    required this.selected,
    required this.onSelect,
  }) : assert(icons.length == tooltips.length);

  final List<IconData> icons;
  final List<String> tooltips;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final tick = HapticsScope.of(context);
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<int>(
        showSelectedIcon: false,
        segments: <ButtonSegment<int>>[
          for (var i = 0; i < icons.length; i++)
            ButtonSegment<int>(
              value: i,
              icon: Icon(icons[i], size: 20),
              tooltip: tooltips[i],
            ),
        ],
        selected: <int>{selected},
        onSelectionChanged: (picked) {
          tick();
          onSelect(picked.first);
        },
      ),
    );
  }
}

/// The liquid-glass selector: only the selected choice is filled, like the
/// settings selectors in the screenshot. [icons] replaces the labels with
/// icons and uses the labels as tooltips.
class MSoftSelector extends StatelessWidget {
  const MSoftSelector({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelect,
    this.icons,
  }) : assert(icons == null || icons.length == labels.length);

  final List<String> labels;
  final List<IconData>? icons;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final tick = HapticsScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(18);
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        for (var i = 0; i < labels.length; i++)
          Padding(
            padding: EdgeInsetsDirectional.only(start: i == 0 ? 0 : 6),
            child: Material(
              color: selected == i
                  ? scheme.onSurface.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: radius,
              child: InkWell(
                borderRadius: radius,
                onTap: () {
                  if (i == selected) return;
                  tick();
                  onSelect(i);
                },
                child: Tooltip(
                  message: labels[i],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    child: icons == null
                        ? Text(
                            labels[i],
                            style: TextStyle(
                              color: selected == i
                                  ? scheme.onSurface
                                  : scheme.onSurfaceVariant,
                              fontWeight: selected == i
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          )
                        : Icon(
                            icons![i],
                            size: 20,
                            color: selected == i
                                ? scheme.onSurface
                                : scheme.onSurfaceVariant,
                          ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ---- inputs ----------------------------------------------------------------

/// File name (or "-") with a Choose button and an optional clear button.
/// A [FileImage] that is a different image when the file's contents change, not
/// only its path: the file picker may copy another image to the same cache
/// path, and Flutter would otherwise keep showing the old one.
class _StampedFileImage extends FileImage {
  const _StampedFileImage(super.file, this.stamp);

  final int stamp;

  @override
  bool operator ==(Object other) =>
      super == other && other is _StampedFileImage && other.stamp == stamp;

  @override
  int get hashCode => Object.hash(super.hashCode, stamp);
}

/// A square preview of the image at [path] that grows out of its pane when a
/// file is chosen (the pane expands with it) and folds back when it is cleared.
/// Place it directly under the file row, in the same column, so a collapsed
/// preview leaves no gap.
class MImagePreview extends StatefulWidget {
  const MImagePreview({super.key, required this.path});

  final String path;

  @override
  State<MImagePreview> createState() => _MImagePreviewState();
}

class _MImagePreviewState extends State<MImagePreview> {
  /// The last chosen path, kept while folding away so the image does not
  /// vanish before the pane has finished shrinking.
  String _shown = '';
  int _stamp = 0;

  @override
  void initState() {
    super.initState();
    _remember();
  }

  @override
  void didUpdateWidget(MImagePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    _remember();
  }

  void _remember() {
    final path = widget.path.trim();
    if (path.isEmpty) return;
    _shown = path;
    try {
      final file = File(path);
      _stamp = Object.hash(file.lastModifiedSync(), file.lengthSync());
    } on FileSystemException {
      _stamp = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.path.trim().isNotEmpty;
    final scheme = Theme.of(context).colorScheme;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 320);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: visible ? 1 : 0),
      duration: duration,
      curve: Curves.easeOutCubic,
      child: _shown.isEmpty
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: AnimatedSwitcher(
                        duration: duration,
                        child: Image(
                          key: ValueKey<String>('$_shown:$_stamp'),
                          image: ResizeImage(
                            _StampedFileImage(File(_shown), _stamp),
                            width: 600,
                          ),
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          filterQuality: FilterQuality.medium,
                          errorBuilder: (context, error, stackTrace) => ColoredBox(
                            color: scheme.surfaceContainerHighest,
                            child: Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
      builder: (context, t, child) => ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: t,
          child: Opacity(opacity: t, child: child),
        ),
      ),
    );
  }
}

class MFileRow extends StatelessWidget {
  const MFileRow({
    super.key,
    this.label = '',
    required this.path,
    required this.onPick,
    this.onClear,
  });

  final String label;
  final String path;
  final VoidCallback onPick;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final tick = HapticsScope.of(context);
    final name = path.trim().isEmpty ? '-' : path.split(RegExp(r'[\\/]')).last;
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (label.isNotEmpty) MHint(label),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        MButton(onPressed: onPick, child: const Text('Choose')),
        if (onClear != null)
          IconButton(
            tooltip: 'Clear',
            icon: const Icon(Icons.close, size: 18),
            onPressed: () {
              tick();
              onClear!();
            },
          ),
      ],
    );
  }
}

/// Outlined text field that follows [value] when it changes from outside
/// (Regenerate, new project, import) without fighting the user's typing.
class MTextField extends StatefulWidget {
  const MTextField({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.hint,
    this.number = false,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String? label;
  final String? hint;
  final bool number;

  @override
  State<MTextField> createState() => _MTextFieldState();
}

class _MTextFieldState extends State<MTextField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(MTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HyoshiTextField(
      controller: _controller,
      onChanged: widget.onChanged,
      label: widget.label,
      helper: widget.hint,
      keyboardType: widget.number
          ? const TextInputType.numberWithOptions(signed: true)
          : TextInputType.text,
    );
  }
}
