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
    return MaterialApp(
      title: 'Hyoshi',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF5B8DEF),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF5B8DEF),
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.system,
      builder: (context, child) =>
          Material(type: MaterialType.transparency, child: child!),
      home: HyoshiHome(controller: controller),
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

  @override
  void dispose() {
    _chrome.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        return GlassScaffold(
          appBar: GlassAppBar(title: const Text('Hyoshi')),
          bottomBar: GlassTabBar.bottom(
            selectedIndex: _tab,
            onTabSelected: (index) => setState(() => _tab = index),
            tabs: const <GlassTab>[
              GlassTab(icon: Icon(Icons.folder_open), label: 'Files'),
              GlassTab(icon: Icon(Icons.edit), label: 'Metadata'),
              GlassTab(icon: Icon(Icons.download), label: 'Import'),
              GlassTab(icon: Icon(Icons.settings), label: 'Settings'),
            ],
          ),
          body: NotificationListener<ScrollNotification>(
            onNotification: _chrome.handleScroll,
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
                if (widget.controller.error != null)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: HyoshiGlassSurface(
                      padding: const EdgeInsets.all(16),
                      child: Text(widget.controller.error ?? ''),
                    ),
                  ),
              ],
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
