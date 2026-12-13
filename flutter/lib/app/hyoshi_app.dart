import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../widgets/m_kit.dart';
import 'app_controller.dart';
import 'app_settings.dart';
import 'shell.dart';

class HyoshiApp extends StatelessWidget {
  const HyoshiApp({super.key, required this.controller, required this.settings});

  final HyoshiController controller;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    // Rebuilt whenever a setting changes, so every Settings row takes effect
    // immediately.
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => DynamicColorBuilder(
        builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
          return MaterialApp(
            title: 'Hyoshi',
            debugShowCheckedModeBanner: false,
            theme: _theme(Brightness.light, lightDynamic),
            darkTheme: _theme(Brightness.dark, darkDynamic),
            themeMode: switch (settings.themeMode) {
              1 => ThemeMode.light,
              2 => ThemeMode.dark,
              _ => ThemeMode.system,
            },
            builder: (context, child) => HyoshiGlassMode(
              liquid: settings.liquid,
              backdrop: settings.liquid || settings.bgGradient,
              child: HapticsScope(
                tick: controller.tick,
                child: Material(type: MaterialType.transparency, child: child!),
              ),
            ),
            home: HyoshiShell(controller: controller, settings: settings),
          );
        },
      ),
    );
  }

  ThemeData _theme(Brightness brightness, ColorScheme? dynamicScheme) {
    ColorScheme scheme;
    if (settings.monet && dynamicScheme != null) {
      scheme = dynamicScheme;
    } else {
      scheme = ColorScheme.fromSeed(
        seedColor: settings.seedColor != 0
            ? Color(settings.seedColor)
            : const Color(0xFF6750A4),
        brightness: brightness,
      );
    }
    if (brightness == Brightness.dark && settings.amoled) {
      scheme = scheme.copyWith(surface: Colors.black);
    }
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      // 0 = Intern, 1 = Inter, 2 = the platform font.
      fontFamily: switch (settings.fontChoice) {
        1 => 'Inter',
        2 => null,
        _ => 'Intern',
      },
    );
  }
}
