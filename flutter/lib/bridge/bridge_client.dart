import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;

/// The backend the UI talks to.
///
/// Chosen from the platform, never from the window size. A tablet running the
/// desktop layout still uses the mobile backend; the two concerns are kept
/// separate on purpose.
enum BackendKind { mobile, desktop }

BackendKind backendKindForPlatform() => switch (defaultTargetPlatform) {
  TargetPlatform.android ||
  TargetPlatform.iOS ||
  TargetPlatform.fuchsia => BackendKind.mobile,
  TargetPlatform.linux ||
  TargetPlatform.macOS ||
  TargetPlatform.windows => BackendKind.desktop,
};

/// Transport used by the UI to reach the Python core.
///
/// The mobile implementation will talk to `serious_python` with the JSON
/// protocol in `core/hyoshi/bridge.py`. The UI only depends on this interface.
abstract class BridgeClient {
  Stream<String> get progress;

  Future<String> call(String method, [List<Object?> params = const []]);

  void dispose();
}

/// Two v4 UUIDs joined by `_`, the identifier format the game expects.
String newIdentifier() => '${_uuid4()}_${_uuid4()}';

String _uuid4() {
  final random = Random.secure();
  final b = List<int>.generate(16, (_) => random.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  String h(int i) => b[i].toRadixString(16).padLeft(2, '0');
  return '${h(0)}${h(1)}${h(2)}${h(3)}-${h(4)}${h(5)}-${h(6)}${h(7)}-'
      '${h(8)}${h(9)}-${h(10)}${h(11)}${h(12)}${h(13)}${h(14)}${h(15)}';
}

/// Development client: returns the same shapes as gs6_api.py but does no real
/// work. Replace it with the embedded-Python transport for release.
class MemoryBridgeClient implements BridgeClient {
  final StreamController<String> _progress =
      StreamController<String>.broadcast();

  @override
  Stream<String> get progress => _progress.stream;

  Map<String, Object?> _newProject() => <String, Object?>{
        'jacket': '',
        'track': '',
        'track_pre': '',
        'mvs': <Object?>[],
        'charts': <Object?>[
          <String, Object?>{
            'difficulty': 'master',
            'level': 1,
            'path': '',
            'lenient': false,
          },
        ],
        'title': '',
        'charter': '',
        'lyricist': '',
        'composer': '',
        'arranger': '',
        'artist': '',
        'vocals': '',
        'collab': '',
        'original': '',
        'is_full': true,
        'offset_ms': 0,
        'mv_offset_ms': 0,
        'default_vocal_name': '',
        'default_vocal_type': 'original_song',
        'alt_vocals': <Object?>[],
        'identifier': newIdentifier(),
      };

  @override
  Future<String> call(String method, [List<Object?> params = const []]) async {
    switch (method) {
      case 'new_project':
        return jsonEncode(_newProject());
      case 'check_chart':
        return jsonEncode(<String, Object?>{
          'status': 'ok',
          'combo': 0,
          'offset_ms': 0,
        });
      case 'build_zip':
        _progress.add('Packing project…');
        return jsonEncode(<String, Object?>{
          'errors': <Object?>[],
          'path': '(python stubbed) project.zip',
        });
      case 'compile_chart':
        _progress.add('Preparing charts…');
        _progress.add('Packing ACB audio…');
        return jsonEncode(<String, Object?>{
          'errors': <Object?>[],
          'outputs': <Object?>['(python stubbed) chart.gs6'],
          'identifier': newIdentifier(),
        });
      case 'import_level':
      case 'import_zip':
        _progress.add('Importing…');
        return jsonEncode(<String, Object?>{
          ..._newProject(),
          'title': 'Imported (python stubbed)',
        });
      case 'new_uuid':
        return jsonEncode(<String, Object?>{'id': newIdentifier()});
      default:
        return jsonEncode(<String, Object?>{
          'ok': false,
          'error': 'unimplemented method: $method',
        });
    }
  }

  @override
  void dispose() => _progress.close();
}
