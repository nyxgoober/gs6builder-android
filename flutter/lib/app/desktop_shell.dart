import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import 'app_controller.dart';
import 'shell_parts.dart';

/// Width of the sidebar when collapsed to icons.
const double _kRailWidth = 76;

/// Width of the column every sidebar icon is centred in. It fills a collapsed
/// row exactly, so icons stay put while the sidebar animates.
const double _kIconSlot = _kRailWidth - 24;

const Duration _kSidebarDuration = Duration(milliseconds: 250);
const Curve _kSidebarCurve = Curves.easeInOutCubic;

/// Filled counterparts of [kTabIcons], shown on the selected row.
const List<IconData> _selectedIcons = <IconData>[
  Icons.file_download,
  Icons.folder,
  Icons.edit,
  Icons.swap_horiz,
  Icons.settings,
];

/// The desktop layout: a collapsible sidebar, expanded by default, with, Settings pinned at the
/// bottom, and the build actions floating at the bottom right of the content.
class DesktopShell extends StatefulWidget {
  const DesktopShell({
    super.key,
    required this.pages,
    required this.controller,
    required this.barIndex,
    required this.onTab,
    required this.background,
    required this.keyboardUp,
    required this.toast,
    required this.busy,
    required this.status,
  });

  final Widget Function(double bottomPad) pages;
  final HyoshiController controller;
  final int barIndex;
  final ValueChanged<int> onTab;
  final Widget? background;
  final bool keyboardUp;
  final String? toast;
  final bool busy;
  final String status;

  @override
  State<DesktopShell> createState() => _DesktopShellState();
}

class _DesktopShellState extends State<DesktopShell> {
  bool _collapsed = false;

  @override
  Widget build(BuildContext context) {
    final DesktopShell(
      :pages,
      :controller,
      :barIndex,
      :onTab,
      :background,
      :keyboardUp,
      :toast,
      :busy,
      :status,
    ) = widget;
    final sidebarWidth = _collapsed ? _kRailWidth : kSidebarWidth;
    final content = Stack(
      fit: StackFit.expand,
      children: <Widget>[
        pages(kActionRowHeight + 32),
        if (!keyboardUp)
          Positioned(
            right: 24,
            bottom: 24,
            child: ShellActionRow(
              controller: controller,
              solid: false,
              compact: true,
            ),
          ),
      ],
    );
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _kSidebarDuration;
    Widget shell = Row(
      children: <Widget>[
        _Sidebar(
          selected: barIndex,
          onTab: onTab,
          collapsed: _collapsed,
          duration: duration,
          onToggle: () => setState(() => _collapsed = !_collapsed),
        ),
        Expanded(child: content),
      ],
    );
    // Unlike the mobile layout, nothing above the pages paints a surface, so
    // without this Scaffold the bare (black) window shows through them.
    final scheme = Theme.of(context).colorScheme;
    shell = Scaffold(
      backgroundColor: background == null ? scheme.surface : Colors.transparent,
      body: shell,
    );
    if (background != null) {
      shell = Stack(
        fit: StackFit.expand,
        children: <Widget>[background, shell],
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        shell,
        if (toast != null)
          AnimatedPositioned(
            duration: duration,
            curve: _kSidebarCurve,
            left: sidebarWidth + 24,
            right: 24,
            bottom: 24 + kActionRowHeight,
            child: IgnorePointer(
              child: Center(child: ShellToast(text: toast)),
            ),
          ),
        if (busy) ShellBusyOverlay(status: status),
      ],
    );
  }
}

/// Material mode: a flat surface with roomy rows, the selected one marked by a
/// filled icon and bold label. Liquid mode: translucent, with compact rows,
/// accent icons and a soft highlight on the selection.
class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.selected,
    required this.onTab,
    required this.collapsed,
    required this.duration,
    required this.onToggle,
  });

  final int selected;
  final ValueChanged<int> onTab;
  final bool collapsed;
  final Duration duration;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final liquid = HyoshiGlassMode.of(context);
    final radius = BorderRadius.circular(liquid ? 8 : 24);

    Widget item(int index) {
      final active = selected == index;
      final textColor = active ? scheme.onSurface : scheme.onSurfaceVariant;
      final icon = Icon(
        active ? _selectedIcons[index] : kTabIcons[index],
        size: liquid ? 20 : 24,
        color: liquid ? scheme.primary : textColor,
      );
      final row = Material(
        color: liquid && active
            ? scheme.onSurface.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () => onTab(index),
          child: SizedBox(
            height: liquid ? 36 : 48,
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: _kIconSlot,
                  height: double.infinity,
                  // The tooltip wraps only the icon, so toggling it leaves the
                  // animating label's state alone.
                  child: collapsed
                      ? Tooltip(
                          message: kTabLabels[index],
                          child: Center(child: icon),
                        )
                      : Center(child: icon),
                ),
                Expanded(
                  child: AnimatedOpacity(
                    opacity: collapsed ? 0 : 1,
                    duration: duration,
                    curve: _kSidebarCurve,
                    child: Text(
                      kTabLabels[index],
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.clip,
                      style: TextStyle(
                        color: textColor,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: liquid ? 2 : 6),
        child: row,
      );
    }

    final items = SafeArea(
      right: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: _kIconSlot,
                child: Center(
                  child: IconButton(
                    tooltip: collapsed ? 'Expand sidebar' : 'Collapse sidebar',
                    onPressed: onToggle,
                    icon: Icon(collapsed ? Icons.menu : Icons.menu_open),
                  ),
                ),
              ),
            ),
          ),
          item(0),
          item(1),
          item(2),
          item(3),
          const Spacer(),
          if (liquid) Divider(height: 16, color: scheme.outlineVariant),
          item(4),
          const SizedBox(height: 12),
        ],
      ),
    );

    return AnimatedContainer(
      duration: duration,
      curve: _kSidebarCurve,
      width: collapsed ? _kRailWidth : kSidebarWidth,
      child: liquid
          ? HyoshiGlassSurface(radius: 0, clarity: 0.3, child: items)
          : ColoredBox(color: scheme.surfaceContainerLow, child: items),
    );
  }
}
