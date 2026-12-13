import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app_controller.dart';
import 'app/app_settings.dart';
import 'app/hyoshi_app.dart';
import 'bridge/bridge_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await LiquidGlassWidgets.initialize();

  // Shows the Mornye-derived files' license on the Licenses page.
  LicenseRegistry.addLicense(() async* {
    final lgpl = await rootBundle.loadString('third_party/mornye/LICENSE');
    final gpl = await rootBundle.loadString('third_party/mornye/COPYING');
    yield LicenseEntryWithLineBreaks(
      <String>['Mornye (liquid glass components)'],
      'Copyright 2026 zarzet\n'
      'https://github.com/mornyeapp/mornye\n\n'
      'Portions: lib/glass/glass_press.dart, liquid_backdrop.dart, '
      'glass_menu.dart, glass_dialog.dart, glass_slider.dart, '
      'glass_switch.dart\n\n'
      '$lgpl\n\n----------------------------------------\n\n$gpl',
    );
  });

  final settings = await AppSettings.load();
  // Backend follows the platform, not the window size: a tablet with the
  // desktop sidebar still gets the mobile backend. Both are stubbed for now.
  final backend = backendKindForPlatform();
  final bridge = switch (backend) {
    BackendKind.desktop => MemoryBridgeClient(),
    BackendKind.mobile => MemoryBridgeClient(),
  };
  final controller = HyoshiController(bridge, settings);
  await controller.start();

  runApp(
    LiquidGlassWidgets.wrap(
      brightnessResolver: Theme.maybeBrightnessOf,
      child: HyoshiApp(controller: controller, settings: settings),
    ),
  );
}
