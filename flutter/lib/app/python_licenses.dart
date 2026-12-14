import 'dart:convert';

import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart' show rootBundle;

export 'python_licenses.g.dart' show kPythonLicensePackages;

/// Adds the Python backend's licenses (the packages, CPython, Chaquopy, FFmpeg
/// and the upstream builder) to the Licenses page.
///
/// The texts live in `third_party/python/licenses.json`, written by
/// `tool/collect_python_licenses.py` from the wheels themselves. The registry
/// only runs this when the Licenses page is opened, so nothing is read at
/// startup.
void registerPythonLicenses() {
  LicenseRegistry.addLicense(() async* {
    final entries =
        jsonDecode(await rootBundle.loadString('third_party/python/licenses.json'))
            as List<dynamic>;
    for (final raw in entries) {
      final entry = raw as Map<String, dynamic>;
      final text = StringBuffer(entry['text'] as String);
      for (final asset in (entry['append'] as List<dynamic>? ?? const <dynamic>[])) {
        text
          ..write('\n----------------------------------------\n\n')
          ..write(await rootBundle.loadString('$asset'));
      }
      yield LicenseEntryWithLineBreaks(
        (entry['packages'] as List<dynamic>).cast<String>(),
        text.toString(),
      );
    }
  });
}
