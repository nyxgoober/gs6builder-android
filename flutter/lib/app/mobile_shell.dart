import 'package:liquid_glass_widgets/liquid_glass_widgets.dart'
    show GlassScaffold, GlassTab, GlassTabBar;
import 'package:material_ui/material_ui.dart';

import 'app_controller.dart';
import 'shell_parts.dart';

/// The phone layout: a bottom tab bar with the action row floating above it.
class MobileShell extends StatelessWidget {
  const MobileShell({
    super.key,
    required this.pages,
    required this.controller,
    required this.barIndex,
    required this.onTab,
    required this.background,
    required this.hasBackground,
    required this.glassBar,
    required this.keyboardUp,
    required this.inset,
    required this.toast,
    required this.busy,
    required this.status,
  });

  final Widget Function(double bottomPad) pages;
  final HyoshiController controller;
  final int barIndex;
  final ValueChanged<int> onTab;
  final Widget? background;
  final bool hasBackground;
  final bool glassBar;
  final bool keyboardUp;
  final double inset;
  final String? toast;
  final bool busy;
  final String status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // A local, so the null check below can promote it (a field cannot be).
    final background = this.background;
    Widget scaffold;
    double toastBottom;
    if (glassBar) {
      final tabBar = GlassTabBar.bottom(
        selectedIndex: barIndex,
        onTabSelected: onTab,
        selectedIconColor: scheme.primary,
        selectedLabelColor: scheme.primary,
        unselectedIconColor: scheme.onSurfaceVariant,
        unselectedLabelColor: scheme.onSurfaceVariant,
        tabs: <GlassTab>[
          for (var i = 0; i < kTabLabels.length; i++)
            GlassTab(icon: Icon(kTabIcons[i]), label: kTabLabels[i]),
        ],
      );
      final barHeight = tabBar.preferredSize.height;
      // The body runs behind the floating bars, so pad it by their height.
      final bottomPad = keyboardUp
          ? 16.0
          : barHeight + inset + kActionRowHeight + 24;
      toastBottom = barHeight + inset + kActionRowHeight + 24;
      scaffold = GlassScaffold(
        backgroundColor: scheme.surface,
        // Given to the scaffold, not the body, so the glass can sample it.
        background: background,
        bottomBar: keyboardUp ? null : tabBar,
        bodyOverlays: keyboardUp
            ? null
            : <Widget>[
                // One continuous fade from the content down behind the tab
                // bar, so there is no hard edge in the gap above it.
                if (!hasBackground)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: barHeight + inset + kActionRowHeight + 16,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              scheme.surface.withValues(alpha: 0),
                              scheme.surface.withValues(alpha: 0.92),
                              scheme.surface.withValues(alpha: 0.92),
                            ],
                            stops: const <double>[0, 0.3, 1],
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: barHeight + inset,
                  child: ShellActionRow(controller: controller, solid: false),
                ),
              ],
        body: pages(bottomPad),
      );
    } else {
      toastBottom = kActionRowHeight + 96;
      scaffold = Scaffold(
        backgroundColor: background == null ? scheme.surface : Colors.transparent,
        body: Column(
          children: <Widget>[
            Expanded(child: pages(16)),
            if (!keyboardUp)
              ShellActionRow(
                controller: controller,
                solid: background == null,
              ),
          ],
        ),
        bottomNavigationBar: keyboardUp
            ? null
            : NavigationBar(
                selectedIndex: barIndex,
                onDestinationSelected: onTab,
                destinations: <NavigationDestination>[
                  for (var i = 0; i < kTabLabels.length; i++)
                    NavigationDestination(
                      icon: Icon(kTabIcons[i]),
                      label: kTabLabels[i],
                    ),
                ],
              ),
      );
    }
    if (background != null) {
      scaffold = Stack(
        fit: StackFit.expand,
        children: <Widget>[background, scaffold],
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        scaffold,
        if (toast != null)
          Positioned(
            left: 24,
            right: 24,
            bottom: toastBottom,
            child: IgnorePointer(
              child: Center(child: ShellToast(text: toast!)),
            ),
          ),
        if (busy) ShellBusyOverlay(status: status),
      ],
    );
  }
}
