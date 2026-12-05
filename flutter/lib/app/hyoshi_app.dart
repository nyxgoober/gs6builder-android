import 'package:dynamic_color/dynamic_color.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../pages/files_page.dart';
import '../pages/import_page.dart';
import '../pages/metadata_page.dart';
import '../pages/settings_page.dart';
import 'app_controller.dart';

class HyoshiApp extends StatelessWidget {
  const HyoshiApp({super.key, required this.controller});

  final HyoshiController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final seedValue = controller.setting<int>('seed_color', 0);
        final seed = seedValue == 0 ? const Color(0xFF5B8DEF) : Color(seedValue);
        final fontChoice = controller.setting<int>('font_choice', 0);
        final fontFamily = fontChoice == 0
            ? 'Intern'
            : fontChoice == 1
                ? 'Inter'
                : null;
        final amoled = controller.setting<bool>('amoled', false);
        final useDynamic = controller.setting<bool>('monet', false);
        final mode = controller.setting<int>('theme_mode', 0);
        final themeMode = mode == 1
            ? ThemeMode.light
            : mode == 2
                ? ThemeMode.dark
                : ThemeMode.system;

        return DynamicColorBuilder(
          builder: (lightDynamic, darkDynamic) {
            final lightScheme = useDynamic &&
                    lightDynamic != null &&
                    darkDynamic != null
                ? lightDynamic.harmonized()
                : ColorScheme.fromSeed(
                    seedColor: seed,
                    brightness: Brightness.light,
                  );
            final darkBase = useDynamic &&
                    lightDynamic != null &&
                    darkDynamic != null
                ? darkDynamic.harmonized()
                : ColorScheme.fromSeed(
                    seedColor: seed,
                    brightness: Brightness.dark,
                  );
            final darkScheme = amoled
                ? darkBase.copyWith(surface: Colors.black)
                : darkBase;

            return MaterialApp(
              title: 'Hyoshi',
              theme: ThemeData(
                useMaterial3: true,
                colorScheme: lightScheme,
                fontFamily: fontFamily,
              ),
              darkTheme: ThemeData(
                useMaterial3: true,
                colorScheme: darkScheme,
                scaffoldBackgroundColor:
                    amoled ? Colors.black : darkScheme.surface,
                fontFamily: fontFamily,
              ),
              themeMode: themeMode,
              builder: (context, child) =>
                  Material(type: MaterialType.transparency, child: child!),
              home: HyoshiHome(controller: controller),
            );
          },
        );
      },
    );
  }
}

class HyoshiHome extends StatefulWidget {
  const HyoshiHome({super.key, required this.controller});

  final HyoshiController controller;

  @override
  State<HyoshiHome> createState() => _HyoshiHomeState();
}

class _HyoshiHomeState extends State<HyoshiHome> {
  int _tab = 0;
  late final HyoshiChromeController _chrome = HyoshiChromeController();

  static const List<IconData> _icons = <IconData>[
    Icons.folder_open,
    Icons.edit,
    Icons.download,
    Icons.settings,
  ];
  static const List<String> _labels = <String>[
    'Files',
    'Metadata',
    'Import',
    'Settings',
  ];

  @override
  void dispose() {
    _chrome.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    widget.controller.tick();
    setState(() => _tab = index);
  }

  void _showMissing(BuildContext context, List<String> missing) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Missing fields'),
        content: Text(missing.map((field) => '• $field').join('\n')),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final useGlass = widget.controller.setting<bool>('glass_bar', true);
        return GlassScaffold(
          // The large page headings replace the small top app bar.
          appBar: null,
          bottomBar: useGlass
              ? GlassTabBar.bottom(
                  selectedIndex: _tab,
                  onTabSelected: _selectTab,
                  tabs: <GlassTab>[
                    for (var i = 0; i < _icons.length; i++)
                      GlassTab(icon: Icon(_icons[i]), label: _labels[i]),
                  ],
                )
              : NavigationBar(
                  selectedIndex: _tab,
                  onDestinationSelected: _selectTab,
                  destinations: <NavigationDestination>[
                    for (var i = 0; i < _icons.length; i++)
                      NavigationDestination(
                        icon: Icon(_icons[i]),
                        label: _labels[i],
                      ),
                  ],
                ),
          body: NotificationListener<ScrollNotification>(
            onNotification: _chrome.handleScroll,
            child: SafeArea(
              child: Padding(
                // Keep the last list row clear of the floating navbar.
                padding: const EdgeInsets.only(bottom: 112),
                child: Stack(
                  children: <Widget>[
                    IndexedStack(
                      index: _tab,
                      children: <Widget>[
                        FilesPage(controller: widget.controller),
                        MetadataPage(controller: widget.controller),
                        ImportPage(controller: widget.controller),
                        SettingsPage(controller: widget.controller),
                      ],
                    ),
                    if (widget.controller.busy)
                      _ProgressOverlay(status: widget.controller.status),
                    // Floating actions, like the original app: they stay
                    // above the navbar on every page.
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: FilledButton(
                              onPressed: widget.controller.busy ||
                                      !widget.controller.ready
                                  ? null
                                  : () => widget.controller.run('build_zip'),
                              child: const Text('Build zip'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _CompileButton(
                              controller: widget.controller,
                              onMissing: _showMissing,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.controller.error != null)
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 68,
                        child: HyoshiGlassSurface(
                          padding: const EdgeInsets.all(16),
                          child: Text(widget.controller.error ?? ''),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProgressOverlay extends StatelessWidget {
  const _ProgressOverlay({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: AbsorbPointer(
        absorbing: true,
        child: Center(
          child: HyoshiGlassSurface(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(status.isEmpty ? 'Working…' : status),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompileButton extends StatelessWidget {
  const _CompileButton({required this.controller, required this.onMissing});

  final HyoshiController controller;
  final void Function(BuildContext, List<String>) onMissing;

  @override
  Widget build(BuildContext context) {
    final missing = controller.missingFields;
    final theme = Theme.of(context);
    return FilledButton(
      style: missing.isEmpty
          ? null
          : FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              foregroundColor: theme.colorScheme.onSurface,
            ),
      onPressed: controller.busy
          ? null
          : () {
              if (missing.isEmpty) {
                controller.run('compile_chart');
              } else {
                onMissing(context, missing);
              }
            },
      child: const Text('Compile'),
    );
  }
}
