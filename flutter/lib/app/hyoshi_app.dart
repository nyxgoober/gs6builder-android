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
    // Wallpaper colours win over the Neutral scheme. Without this guard the
    // neutral items and surfaces would stay on after Dynamic color is on.
    final useNeutral =
        settings.neutral && !(settings.monet && dynamicScheme != null);
    ColorScheme scheme;
    if (settings.monet && dynamicScheme != null) {
      scheme = dynamicScheme;
    } else if (useNeutral) {
      scheme = _neutralScheme(brightness);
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
    final theme = ThemeData(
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
    // Neutral settings rows take their icon colour from the item instead of
    // the primary colour.
    return useNeutral
        ? theme.copyWith(
            extensions: const <ThemeExtension<dynamic>>[NeutralItemColors()],
          )
        : theme;
  }

  /// A system-like palette: neutral surfaces, no elevation tint, and three
  /// distinct muted roles (blue, green, purple) instead of one tinted seed.
  ColorScheme _neutralScheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return ColorScheme.fromSeed(
      seedColor: const Color(0xFF9E9E9E),
      brightness: brightness,
    ).copyWith(
      primary: dark ? const Color(0xFF8AB4F8) : const Color(0xFF1A73E8),
      onPrimary: dark ? const Color(0xFF0B2545) : Colors.white,
      primaryContainer: dark ? const Color(0xFF174EA6) : const Color(0xFFE8F0FE),
      onPrimaryContainer: dark ? const Color(0xFFD3E3FD) : const Color(0xFF174EA6),
      secondary: dark ? const Color(0xFF81C995) : const Color(0xFF188038),
      onSecondary: dark ? const Color(0xFF0A2E17) : Colors.white,
      secondaryContainer: dark ? const Color(0xFF1E4620) : const Color(0xFFE6F4EA),
      onSecondaryContainer: dark ? const Color(0xFFCEEAD6) : const Color(0xFF137333),
      tertiary: dark ? const Color(0xFFD7AEFB) : const Color(0xFF8430CE),
      onTertiary: dark ? const Color(0xFF2A0D3B) : Colors.white,
      tertiaryContainer: dark ? const Color(0xFF4A235A) : const Color(0xFFF3E8FD),
      onTertiaryContainer: dark ? const Color(0xFFF3DAFC) : const Color(0xFF5B0E8A),
      surface: dark ? const Color(0xFF1B1B1D) : Colors.white,
      onSurface: dark ? const Color(0xFFE8EAED) : const Color(0xFF202124),
      onSurfaceVariant: dark ? const Color(0xFFC4C7C5) : const Color(0xFF5F6368),
      surfaceContainer: dark ? const Color(0xFF28292C) : const Color(0xFFF1F3F4),
      surfaceContainerHigh: dark ? const Color(0xFF303134) : const Color(0xFFE8EAED),
      surfaceContainerHighest: dark
          ? const Color(0xFF35363A)
          : const Color(0xFFE3E5E8),
      outline: dark ? const Color(0xFF8D9190) : const Color(0xFF9AA0A6),
      outlineVariant: dark ? const Color(0xFF3C4043) : const Color(0xFFDADCE0),
      inverseSurface: dark ? const Color(0xFFE8EAED) : const Color(0xFF303134),
      onInverseSurface: dark ? const Color(0xFF303134) : Colors.white,
      // No tinted elevation in the neutral scheme.
      surfaceTint: Colors.transparent,
    );
  }
}
