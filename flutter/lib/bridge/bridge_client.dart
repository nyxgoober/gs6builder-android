import 'dart:async';
import 'dart:convert';

/// Transport used by the UI to reach the Python core.
///
/// The mobile implementation will talk to `serious_python` with the JSON
/// protocol in `core/hyoshi/bridge.py`. The UI only depends on this interface.
abstract class BridgeClient {
  Stream<String> get progress;

  Future<String> call(String method, [List<Object?> params = const []]);

  void dispose();
}

/// Development client: returns the same `new_project` shape as gs6_api.py and
/// records nothing. Replace it with the embedded-Python transport for release.
class MemoryBridgeClient implements BridgeClient {
  final StreamController<String> _progress = StreamController<String>.broadcast();

  @override
  Stream<String> get progress => _progress.stream;

  @override
  Future<String> call(String method, [List<Object?> params = const []]) async {
    switch (method) {
      case 'new_project':
        return jsonEncode(<String, Object?>{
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
          'identifier': '',
        });
      case 'check_chart':
        return jsonEncode(<String, Object?>{
          'status': 'ok',
          'combo': 0,
          'offset_ms': 0,
        });
      case 'build_zip':
      case 'compile_chart':
        _progress.add('Preparing charts…');
        _progress.add('Packing ACB audio…');
        return jsonEncode(<String, Object?>{'ok': true, 'files': <Object?>[]});
      case 'new_uuid':
        return jsonEncode(<String, Object?>{
          'id': DateTime.now().microsecondsSinceEpoch.toString(),
        });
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
