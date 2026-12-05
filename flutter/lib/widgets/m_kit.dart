import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

// Building blocks for the Material look: grouped rows in rounded cards, tonal
// buttons, big collapsing page titles. They mirror MaterialKit.kt.

// ---- haptics --------------------------------------------------------------

/// Gives every row, button and switch below it the controller's debounced
/// tick. Installed above the Navigator so sheets and dialogs get it too.
class HapticsScope extends InheritedWidget {
  const HapticsScope({super.key, required this.tick, required super.child});

  final VoidCallback tick;

  static VoidCallback of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HapticsScope>()?.tick ??
      () {};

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
  });

  final String title;
  final ScrollController scroll;
  final double bottomPad;
  final List<Widget> children;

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
            background: scheme.surface,
            scrolled: scheme.surfaceContainer,
            textColor: scheme.onSurface,
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPad),
          sliver: SliverList.separated(
            itemCount: children.length,
            itemBuilder: (context, index) => children[index],
            separatorBuilder: (_, _) => const SizedBox(height: 20),
          ),
        ),
      ],
    );
  }
}

class _LargeTitleDelegate extends SliverPersistentHeaderDelegate {
  _LargeTitleDelegate({
    required this.title,
    required this.topInset,
    required this.background,
    required this.scrolled,
    required this.textColor,
  });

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
    return ColoredBox(
      color: Color.lerp(background, scrolled, t)!,
      child: Padding(
        padding: EdgeInsets.only(top: topInset, left: 16, right: 16, bottom: 18),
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
  }

  @override
  bool shouldRebuild(_LargeTitleDelegate old) =>
      title != old.title ||
      topInset != old.topInset ||
      background != old.background ||
      scrolled != old.scrolled ||
      textColor != old.textColor;
}

// ---- grouped sections ------------------------------------------------------

/// A small coloured title over a group of rows that are separate cards with
/// tiny gaps and big outer corners.
class MSection extends StatelessWidget {
  const MSection({super.key, required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: scheme.primary,
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < rows.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 2),
            child: Material(
              color: scheme.surfaceContainer,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(i == 0 ? 28 : 6),
                  bottom: Radius.circular(i == rows.length - 1 ? 28 : 6),
                ),
              ),
              child: rows[i],
            ),
          ),
      ],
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
  });

  final VoidCallback? onPressed;
  final Widget child;
  final bool primary;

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
    return primary
        ? FilledButton(onPressed: handler, style: style, child: child)
        : FilledButton.tonal(onPressed: handler, style: style, child: child);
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

Widget _leadingIcon(BuildContext context, IconData? icon) {
  if (icon == null) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(right: 16),
    child: Icon(icon, size: 22, color: Theme.of(context).colorScheme.primary),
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
    return InkWell(
      onTap: () {
        tick();
        onChanged(!value);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: <Widget>[
            _leadingIcon(context, icon),
            Expanded(child: _RowTexts(title, summary)),
            const SizedBox(width: 16),
            // The whole row is the tap target; the switch only displays state.
            IgnorePointer(child: Switch(value: value, onChanged: (_) {})),
          ],
        ),
      ),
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
            _leadingIcon(context, icon),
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: <Widget>[
            _leadingIcon(context, icon),
            Expanded(child: _RowTexts(title, current)),
            const SizedBox(width: 16),
            Icon(
              Icons.expand_more,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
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

// ---- inputs ----------------------------------------------------------------

/// File name (or "-") with a Choose button and an optional clear button.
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
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      keyboardType: widget.number
          ? const TextInputType.numberWithOptions(signed: true)
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.hint,
        helperMaxLines: 3,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
