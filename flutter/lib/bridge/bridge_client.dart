import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;

import 'bridge_types.dart';

export 'bridge_types.dart';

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

/// UI-only client: returns the same shapes as the Python core but does no real
/// work. Select it with `--dart-define=HYOSHI_BRIDGE=memory` to work on the UI
/// without Python.
class MemoryBridgeClient implements BridgeClient {
  final StreamController<String> _progress =
      StreamController<String>.broadcast();

  @override
  Stream<String> get progress => _progress.stream;

  @override
  Future<void> start() async {}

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
  Future<String> call(
    String method, [
    List<Object?> params = const <Object?>[],
  ]) async {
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
        throw BridgeException('AttributeError', 'unimplemented method: $method');
    }
  }

  @override
  void dispose() => _progress.close();
}
