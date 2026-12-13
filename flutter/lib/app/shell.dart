import 'dart:async';

import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart'
    show GlassScaffold, GlassTab, GlassTabBar;
import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../pages/files_page.dart';
import '../pages/metadata_page.dart';
import '../pages/settings_page.dart';
import '../widgets/m_kit.dart';
import 'app_controller.dart';
import 'app_settings.dart';
import 'popups.dart';
import 'sheets.dart';

/// Height of the Build zip / Compile row that floats above the tab bar.
const double kActionRowHeight = 64;

const List<IconData> _tabIcons = <IconData>[
  Icons.file_download_outlined,
  Icons.folder_outlined,
  Icons.edit_outlined,
  Icons.settings_outlined,
];

/// Tab bar + swipeable pages + the floating action row.
///
/// Layout contract: the pages are padded at the bottom by exactly the height of
/// whatever floats over them (action row, tab bar, system inset), so no row can
/// end up behind the navigation bar.
class HyoshiShell extends StatefulWidget {
  const HyoshiShell({
    super.key,
    required this.controller,
    required this.settings,
  });

  final HyoshiController controller;
  final AppSettings settings;

  @override
  State<HyoshiShell> createState() => _HyoshiShellState();
}

class _HyoshiShellState extends State<HyoshiShell> implements HyoshiDialogs {
  final PageController _pager = PageController();

  /// The pager moves between the Material and glass scaffolds when the
  /// interface style or tab-bar setting changes. Keeping its element (and so
  /// its scroll position) across that move stops the page — and with it the
  /// selected tab — snapping back to the first one.
  final GlobalKey _pagerKey = GlobalKey(debugLabel: 'HyoshiShellPager');
  final List<ScrollController> _scrolls = List<ScrollController>.generate(
    3,
    (_) => ScrollController(),
  );
  int _page = 0;

  /// Tab we are animating towards after a tap. While set, the pages that fly
  /// past on the way must not move the bar's selection.
  int? _navTarget;
  int _navToken = 0;
  bool _importOpen = false;
  String? _toast;
  Timer? _toastTimer;

  HyoshiController get c => widget.controller;
  AppSettings get s => widget.settings;

  @override
  void initState() {
    super.initState();
    c.dialogs = this;
    if (s.updateCheck) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => c.checkForUpdate(manual: false),
      );
    }
  }

  @override
  void dispose() {
    if (c.dialogs == this) c.dialogs = null;
    _toastTimer?.cancel();
    _pager.dispose();
    for (final controller in _scrolls) {
      controller.dispose();
    }
    super.dispose();
  }

  // ---- HyoshiDialogs ------------------------------------------------------

  @override
  Future<bool> confirm({
    required String title,
    required String body,
    required String confirmText,
  }) async {
    final result = await showHyoshiDialog<bool>(
      context: context,
      builder: (dialogContext) => HyoshiAlert(
        title: title,
        content: Text(body),
        actions: <AlertAction>[
          AlertAction('Cancel', () => Navigator.of(dialogContext).pop(false)),
          AlertAction(
            confirmText,
            () => Navigator.of(dialogContext).pop(true),
            primary: true,
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Future<void> info({String? title, required String body}) {
    return showHyoshiDialog<void>(
      context: context,
      builder: (dialogContext) => HyoshiAlert(
        title: title,
        content: Text(body),
        actions: <AlertAction>[
          AlertAction(
            'OK',
            () => Navigator.of(dialogContext).pop(),
            primary: true,
          ),
        ],
      ),
    );
  }

  @override
  Future<bool?> compileSheet() {
    return showHyoshiSheet<bool>(
      context: context,
      builder: (_) => const CompileSheet(),
    );
  }

  @override
  void toast(String message) {
    _toastTimer?.cancel();
    setState(() => _toast = message);
    _toastTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  // ---- navigation ---------------------------------------------------------

  void _onTab(int index) {
    if (index == 0) {
      _openImport();
      return;
    }
    final page = index - 1;
    if (page == _page) return;
    c.tick();
    final token = ++_navToken;
    setState(() {
      _page = page;
      _navTarget = page;
    });
    _pager
        .animateToPage(
          page,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() {
          // A newer tap owns the target now; only clear our own.
          if (token == _navToken) _navTarget = null;
        });
  }

  Future<void> _openImport() async {
    if (_importOpen) return;
    c.tick();
    setState(() => _importOpen = true);
    await showHyoshiSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ImportSheet(controller: c),
    );
    if (mounted) setState(() => _importOpen = false);
  }

  // ---- build ----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[c, s]),
      builder: (context, _) => _buildShell(context),
    );
  }

  Widget _pages(double bottomPad) {
    return PageView(
      key: _pagerKey,
      controller: _pager,
      onPageChanged: (page) {
        if (_navTarget != null) return;
        c.tick();
        setState(() => _page = page);
      },
      children: <Widget>[
        _KeepAlive(
          child: FilesPage(
            controller: c,
            scroll: _scrolls[0],
            bottomPad: bottomPad,
          ),
        ),
        _KeepAlive(
          child: MetadataPage(
            controller: c,
            scroll: _scrolls[1],
            bottomPad: bottomPad,
          ),
        ),
        _KeepAlive(
          child: SettingsPage(
            controller: c,
            settings: s,
            scroll: _scrolls[2],
            bottomPad: bottomPad,
          ),
        ),
      ],
    );
  }

  Widget _buildShell(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final keyboardUp = MediaQuery.viewInsetsOf(context).bottom > 0;
    final barIndex = _importOpen ? 0 : _page + 1;
    final inset = MediaQuery.paddingOf(context).bottom;

    final hasBackground = s.liquid || s.bgGradient;
    final Widget? background = hasBackground
        ? HyoshiBackground(
            gradient: s.bgGradient ? AppSettings.parseColors(s.bgColors) : null,
            begin: switch (s.bgDirection) {
              0 => Alignment.topCenter,
              2 => Alignment.centerLeft,
              3 => Alignment.bottomLeft,
              _ => Alignment.topLeft,
            },
            strength: s.bgStrength.clamp(30, 100) / 100,
          )
        : null;

    Widget scaffold;
    double toastBottom;
    if (s.glassBar || s.liquid) {
      final tabBar = GlassTabBar.bottom(
        selectedIndex: barIndex,
        onTabSelected: _onTab,
        selectedIconColor: scheme.primary,
        selectedLabelColor: scheme.primary,
        unselectedIconColor: scheme.onSurfaceVariant,
        unselectedLabelColor: scheme.onSurfaceVariant,
        tabs: <GlassTab>[
          for (var i = 0; i < kTabLabels.length; i++)
            GlassTab(icon: Icon(_tabIcons[i]), label: kTabLabels[i]),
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
                  child: _ActionRow(controller: c, solid: false),
                ),
              ],
        body: _pages(bottomPad),
      );
    } else {
      toastBottom = kActionRowHeight + 96;
      scaffold = Scaffold(
        backgroundColor: background == null
            ? scheme.surface
            : Colors.transparent,
        body: Column(
          children: <Widget>[
            Expanded(child: _pages(16)),
            if (!keyboardUp)
              _ActionRow(controller: c, solid: background == null),
          ],
        ),
        bottomNavigationBar: keyboardUp
            ? null
            : NavigationBar(
                selectedIndex: barIndex,
                onDestinationSelected: _onTab,
                destinations: <NavigationDestination>[
                  for (var i = 0; i < kTabLabels.length; i++)
                    NavigationDestination(
                      icon: Icon(_tabIcons[i]),
                      label: kTabLabels[i],
                    ),
                ],
              ),
      );
      if (background != null) {
        scaffold = Stack(
          fit: StackFit.expand,
          children: <Widget>[background, scaffold],
        );
      }
    }

    final iconBrightness = dark ? Brightness.light : Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: iconBrightness,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: iconBrightness,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          scaffold,
          if (_toast != null)
            Positioned(
              left: 24,
              right: 24,
              bottom: toastBottom,
              child: IgnorePointer(
                child: Center(child: _Toast(text: _toast!)),
              ),
            ),
          if (c.busy) _BusyOverlay(status: c.status),
        ],
      ),
    );
  }
}

/// Build zip + Compile. Compile turns primary once everything required is in.
class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.controller, required this.solid});

  final HyoshiController controller;

  /// True in the plain layout, where the row sits on a solid background. In the
  /// glass layout the shell paints one fade behind the row and the tab bar.
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final bg = Theme.of(context).colorScheme.surface;
    final canCompile = c.ready && c.missingFields().isEmpty;
    final row = SizedBox(
      height: kActionRowHeight,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(
          spacing: 8,
          children: <Widget>[
            Expanded(
              child: SizedBox.expand(
                child: MButton(
                  floating: true,
                  onPressed: c.ready && !c.busy ? c.buildZip : null,
                  child: const Text('Build zip'),
                ),
              ),
            ),
            Expanded(
              child: SizedBox.expand(
                child: MButton(
                  floating: true,
                  primary: canCompile,
                  onPressed: c.busy ? null : c.onCompilePressed,
                  child: const Text('Compile'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return solid ? ColoredBox(color: bg, child: row) : row;
  }
}

/// Keeps a page (and so its fields) alive while it is off screen.
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class _Toast extends StatelessWidget {
  const _Toast({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.inverseSurface,
      shape: const StadiumBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Text(text, style: TextStyle(color: scheme.onInverseSurface)),
      ),
    );
  }
}

/// While Python works, lock the whole app behind a progress dialog.
class _BusyOverlay extends StatelessWidget {
  const _BusyOverlay({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        const ModalBarrier(color: Color(0x66000000), dismissible: false),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _BusyCard(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: <Widget>[
                      Text(
                        'Working…',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const LinearProgressIndicator(),
                      Text(status, style: theme.textTheme.bodyMedium),
                    ],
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

class _BusyCard extends StatelessWidget {
  const _BusyCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (HyoshiGlassMode.of(context)) {
      return HyoshiGlassPanel(radius: 32, child: child);
    }
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: child,
    );
  }
}
