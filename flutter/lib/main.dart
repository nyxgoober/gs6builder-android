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

  final settings = await AppSettings.load();
  // Swap MemoryBridgeClient for the embedded-Python transport when it exists.
  final bridge = MemoryBridgeClient();
  final controller = HyoshiController(bridge, settings);
  await controller.start();

  runApp(
    LiquidGlassWidgets.wrap(
      brightnessResolver: Theme.maybeBrightnessOf,
      child: HyoshiApp(controller: controller, settings: settings),
    ),
  );
}
