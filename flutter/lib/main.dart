// Component gallery only. This is NOT the product UI; it exists to exercise
// the glass components until the real form pages are written.

import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'glass/glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LiquidGlassWidgets.initialize();
  runApp(
    LiquidGlassWidgets.wrap(
      brightnessResolver: Theme.maybeBrightnessOf,
      child: const HyoshiGlassGallery(),
    ),
  );
}

class HyoshiGlassGallery extends StatefulWidget {
  const HyoshiGlassGallery({super.key});

  @override
  State<HyoshiGlassGallery> createState() => _HyoshiGlassGalleryState();
}

class _HyoshiGlassGalleryState extends State<HyoshiGlassGallery> {
  int _tab = 0;
  double _clarity = HyoshiGlassTokens.defaultClarity;
  final HyoshiChromeController _chrome = HyoshiChromeController();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
      home: GlassScaffold(
        appBar: GlassAppBar(title: const Text('Hyoshi glass gallery')),
        bottomBar: GlassTabBar.bottom(
          selectedIndex: _tab,
          onTabSelected: (index) => setState(() => _tab = index),
          tabs: const [
            GlassTab(icon: Icon(Icons.layers), label: 'Surfaces'),
            GlassTab(icon: Icon(Icons.tune), label: 'Clarity'),
            GlassTab(icon: Icon(Icons.widgets), label: 'Chrome'),
          ],
        ),
        body: NotificationListener<ScrollNotification>(
          onNotification: _chrome.handleScroll,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
            children: [
              HyoshiGlassSurface(
                clarity: _clarity,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Frosted surface',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Clarity is quantized into four shared blur filters. '
                      'High-contrast hosts and devices without shader '
                      'filters fall back to plain blur.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              HyoshiGlassSurface(
                clarity: _clarity,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    Slider(
                      value: _clarity,
                      onChanged: (value) => setState(() => _clarity = value),
                    ),
                    Text('Clarity: ${(_clarity * 100).round()}%'),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              HyoshiGlassSurface(
                clarity: _clarity,
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Chrome collapse: ${_chrome.value ? "minimized" : "expanded"}',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
