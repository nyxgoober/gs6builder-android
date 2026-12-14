import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../bridge/bridge_client.dart' show BackendKind, backendKindForPlatform;
import '../glass/glass.dart';
import '../pages/convert_page.dart';
import '../pages/files_page.dart';
import '../pages/licenses_page.dart';
import '../pages/metadata_page.dart';
import '../pages/settings_page.dart';
import 'app_controller.dart';
import 'app_settings.dart';
import 'desktop_shell.dart';
import 'mobile_shell.dart';
import 'popups.dart';
import 'sheets.dart';
import 'shell_parts.dart';

/// Tab bar + swipeable pages + the floating action row.
///
/// Layouts are split in two: [MobileShell] owns the bottom bar and
/// [DesktopShell] the sidebar. This widget owns the pages, navigation and
/// dialogs they share.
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

  /// The pager moves between the mobile and desktop shells when the window is
  /// resized. Keeping its element (and so its scroll position) across that
  /// move stops the page — and with it the selected tab — snapping back.
  final GlobalKey _pagerKey = GlobalKey(debugLabel: 'HyoshiShellPager');
  final List<ScrollController> _scrolls = List<ScrollController>.generate(
    4,
    (_) => ScrollController(),
  );
  int _page = 0;

  /// Tab we are animating towards after a tap. While set, the pages that fly
  /// past on the way must not move the bar's selection.
  int? _navTarget;
  int _navToken = 0;
  bool _importOpen = false;

  /// Licenses is a view inside the Settings tab, so the sidebar or tab bar
  /// stays put. A null group is the category index.
  bool _licensesOpen = false;
  LicenseGroup? _licenseGroup;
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

  void _licensesBack() {
    setState(() {
      if (_licenseGroup != null) {
        _licenseGroup = null;
      } else {
        _licensesOpen = false;
      }
    });
  }

  void _onTab(int index) {
    if (index == 0) {
      _openImport();
      return;
    }
    final page = index - 1;
    if (page == _page) {
      // Tapping Settings again returns from Licenses.
      if (page == 3 && _licensesOpen) {
        c.tick();
        setState(() {
          _licensesOpen = false;
          _licenseGroup = null;
        });
      }
      return;
    }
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
      builder: (context, _) {
        final theme = Theme.of(context);
        final dark = theme.brightness == Brightness.dark;
        final keyboardUp = MediaQuery.viewInsetsOf(context).bottom > 0;
        final barIndex = _importOpen ? 0 : _page + 1;
        final hasBackground = s.liquid || s.bgGradient;
        final background = hasBackground
            ? HyoshiBackground(
                gradient: s.bgGradient
                    ? AppSettings.parseColors(s.bgColors)
                    : null,
                begin: switch (s.bgDirection) {
                  0 => Alignment.topCenter,
                  2 => Alignment.centerLeft,
                  3 => Alignment.bottomLeft,
                  _ => Alignment.topLeft,
                },
                strength: s.bgStrength.clamp(30, 100) / 100,
              )
            : null;

        final Widget shell =
            MediaQuery.sizeOf(context).width >= kDesktopUiBreakpoint
            ? DesktopShell(
                pages: _pages,
                controller: c,
                barIndex: barIndex,
                onTab: _onTab,
                background: background,
                keyboardUp: keyboardUp,
                toast: _toast,
                busy: c.busy,
                status: c.status,
              )
            : MobileShell(
                pages: _pages,
                controller: c,
                barIndex: barIndex,
                onTab: _onTab,
                background: background,
                hasBackground: hasBackground,
                glassBar: s.glassBar || s.liquid,
                keyboardUp: keyboardUp,
                inset: MediaQuery.paddingOf(context).bottom,
                toast: _toast,
                busy: c.busy,
                status: c.status,
              );

        final iconBrightness = dark ? Brightness.light : Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: iconBrightness,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: iconBrightness,
            systemNavigationBarContrastEnforced: false,
          ),
          // The system back button steps out of Licenses before leaving.
          child: PopScope<Object?>(
            canPop: _page != 3 || !_licensesOpen,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _licensesBack();
            },
            child: shell,
          ),
        );
      },
    );
  }

  Widget _pages(double bottomPad) {
    return PageView(
      key: _pagerKey,
      controller: _pager,
      // Desktop builds switch pages from the sidebar only: a trackpad or wheel
      // swipe must not carry you to another page. Taps still animate the pager.
      physics: backendKindForPlatform() == BackendKind.desktop
          ? const NeverScrollableScrollPhysics()
          : null,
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
          child: ConvertPage(
            controller: c,
            scroll: _scrolls[2],
            bottomPad: bottomPad,
          ),
        ),
        _KeepAlive(
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              // Kept mounted so it is still scrolled to the same place on
              // the way back.
              Offstage(
                offstage: _licensesOpen,
                child: SettingsPage(
                  controller: c,
                  settings: s,
                  scroll: _scrolls[3],
                  bottomPad: bottomPad,
                  onOpenLicenses: () => setState(() => _licensesOpen = true),
                ),
              ),
              if (_licensesOpen)
                TweenAnimationBuilder<double>(
                  key: ValueKey<LicenseGroup?>(_licenseGroup),
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 200),
                  builder: (_, value, child) =>
                      Opacity(opacity: value, child: child),
                  child: LicensesPage(
                    group: _licenseGroup,
                    onOpenGroup: (group) =>
                        setState(() => _licenseGroup = group),
                    onBack: _licensesBack,
                    bottomPad: bottomPad,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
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
