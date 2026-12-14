import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'bridge_types.dart';
import 'python_runtime.dart';

/// Desktop transport: a `python -m hyoshi` child process, one JSON object per
/// line each way. Requests are answered in order, one at a time (the Python
/// side serialises them); progress events arrive while a request runs.
class StdioBridgeClient implements BridgeClient {
  StdioBridgeClient({PythonRuntime Function()? resolve})
    : _resolve = resolve ?? PythonRuntime.discover;

  final PythonRuntime Function() _resolve;
  final StreamController<String> _progress =
      StreamController<String>.broadcast();
  final Map<int, Completer<Object?>> _pending = <int, Completer<Object?>>{};
  final List<String> _stderrTail = <String>[];
  Process? _process;
  Future<void>? _starting;
  int _nextId = 1;
  bool _exited = false;

  @override
  Stream<String> get progress => _progress.stream;

  @override
  Future<void> start() => _starting ??= _start();

  Future<void> _start() async {
    final runtime = _resolve();
    final Process process;
    try {
      process = await Process.start(
        runtime.executable,
        runtime.arguments,
        environment: runtime.environment,
        workingDirectory: runtime.workingDirectory,
      );
    } on ProcessException catch (e) {
      throw BridgeException(
        'ProcessException',
        "Couldn't start Python (${runtime.executable}): ${e.message}",
      );
    }
    _process = process;
    process.stdin.encoding = utf8;
    // A broken pipe is reported through _onExit, not as an unhandled error.
    unawaited(process.stdin.done.then<void>((_) {}, onError: (_) {}));
    process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(_onLine);
    process.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen(_onErrorLine);
    unawaited(process.exitCode.then(_onExit));
    // No arguments: Python finds ffmpeg, the base bundles and its scratch
    // folder itself (see Service.init).
    await _request('init', const <Object?>['', '', '']);
  }

  void _onLine(String line) {
    final message = BridgeMessage.parse(line);
    if (message == null) return;
    if (message.isProgress) {
      if (!_progress.isClosed) _progress.add(message.progress!);
      return;
    }
    final completer = _pending.remove(message.id);
    if (completer == null) return;
    if (message.isError) {
      completer.completeError(message.error!);
    } else {
      completer.complete(message.result);
    }
  }

  void _onErrorLine(String line) {
    _stderrTail.add(line);
    if (_stderrTail.length > 40) _stderrTail.removeAt(0);
  }

  void _onExit(int code) {
    _exited = true;
    final tail = _stderrTail.isEmpty ? '' : '\n\n${_stderrTail.join('\n')}';
    final error = BridgeException(
      'PythonExited',
      'The Python backend stopped (exit code $code).$tail',
    );
    for (final completer in _pending.values) {
      completer.completeError(error);
    }
    _pending.clear();
  }

  Future<Object?> _request(String method, List<Object?> params) {
    final process = _process;
    if (process == null || _exited) {
      return Future<Object?>.error(
        const BridgeException('NotRunning', 'The Python backend is not running.'),
      );
    }
    final id = _nextId++;
    final completer = Completer<Object?>();
    _pending[id] = completer;
    process.stdin.writeln(encodeBridgeRequest(id, method, params));
    return completer.future;
  }

  @override
  Future<String> call(
    String method, [
    List<Object?> params = const <Object?>[],
  ]) async => jsonEncode(await _request(method, params));

  @override
  void dispose() {
    _process?.stdin.close();
    _process?.kill();
    _progress.close();
  }
}
