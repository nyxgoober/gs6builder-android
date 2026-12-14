import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app_controller.dart';
import 'app/app_settings.dart';
import 'app/hyoshi_app.dart';
import 'app/python_licenses.dart';
import 'bridge/bridge_client.dart';
import 'bridge/channel_host.dart';
import 'bridge/output_sink.dart';
import 'bridge/stdio_bridge_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await LiquidGlassWidgets.initialize();

  // The bundled fonts. Flutter does not collect licenses for app assets.
  LicenseRegistry.addLicense(() async* {
    final ofl = await rootBundle.loadString('third_party/fonts/OFL.txt');
    for (final (name, copyright) in const <(String, String)>[
      ('Inter (font)', 'Copyright 2016 The Inter Project Authors'),
      (
        'Intern (font)',
        'Copyright 2016 The Inter Project Authors. Copyright 2026 Luke.',
      ),
    ]) {
      yield LicenseEntryWithLineBreaks(<String>[name], '$copyright\n\n$ofl');
    }
  });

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

  registerPythonLicenses();

  final settings = await AppSettings.load();
  // Backend follows the platform, not the window size: a tablet with the
  // desktop sidebar still gets the mobile backend. Desktop runs a Python child
  // process; Android runs Python in-process through Chaquopy.
  // `--dart-define=HYOSHI_BRIDGE=memory` swaps in a stub for UI-only work.
  const stub = String.fromEnvironment('HYOSHI_BRIDGE') == 'memory';
  final BridgeClient bridge;
  final OutputSink? output;
  if (stub) {
    bridge = MemoryBridgeClient();
    output = null;
  } else {
    switch (backendKindForPlatform()) {
      case BackendKind.desktop:
        bridge = StdioBridgeClient();
        output = DirectoryOutputSink();
      case BackendKind.mobile:
        final host = ChannelHost();
        bridge = host;
        output = host;
    }
  }
  final controller = HyoshiController(bridge, settings, output: output);
  await controller.start();

  runApp(
    LiquidGlassWidgets.wrap(
      brightnessResolver: Theme.maybeBrightnessOf,
      child: HyoshiApp(controller: controller, settings: settings),
    ),
  );
}
