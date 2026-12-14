import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

import 'bridge_types.dart';
import 'output_sink.dart';

/// Android: the Kotlin host (`HyoshiHost`, in `android_overlay/kotlin`) runs the
/// core in-process through Chaquopy and writes to scoped storage.
///
/// One channel pair carries the same JSON lines as the desktop pipe: `call`
/// sends a request line and returns the reply line, and progress events
/// arrive on the event channel while it runs.
class ChannelHost implements BridgeClient, OutputSink {
  ChannelHost({MethodChannel? method, EventChannel? events})
    : _method = method ?? const MethodChannel('us.crafties.hyoshi/host'),
      _events = events ?? const EventChannel('us.crafties.hyoshi/progress');

  final MethodChannel _method;
  final EventChannel _events;
  final StreamController<String> _progress =
      StreamController<String>.broadcast();
  StreamSubscription<dynamic>? _subscription;
  Future<void>? _starting;
  int _nextId = 1;

  @override
  Stream<String> get progress => _progress.stream;

  @override
  Future<void> start() => _starting ??= _start();

  Future<void> _start() async {
    _subscription = _events.receiveBroadcastStream().listen((dynamic line) {
      final message = BridgeMessage.parse('$line');
      if (message != null && message.isProgress) {
        _progress.add(message.progress!);
      }
    });
    // Extracts the base bundles, links ffmpeg, starts Python and runs `init`.
    await _guard(() => _method.invokeMethod<void>('start'));
  }

  @override
  Future<String> call(
    String method, [
    List<Object?> params = const <Object?>[],
  ]) async {
    final request = encodeBridgeRequest(_nextId++, method, params);
    final reply = await _guard(
      () => _method.invokeMethod<String>('call', request),
    );
    final message = BridgeMessage.parse(reply ?? '');
    if (message == null || message.isProgress) {
      throw const BridgeException('BadReply', 'The Python backend sent no reply.');
    }
    if (message.isError) throw message.error!;
    return jsonEncode(message.result);
  }

  @override
  Future<String> save(String path, String folder) async =>
      await _guard<String?>(
        () => _method.invokeMethod<String>(
          'saveOutput',
          <String, String>{'path': path, 'folder': folder},
        ),
      ) ??
      path;

  @override
  Future<void> grantFolder(String folder, String previous) => _guard(
    () => _method.invokeMethod<void>(
      'grantFolder',
      <String, String>{'folder': folder, 'previous': previous},
    ),
  );

  @override
  Future<void> releaseFolder(String folder) => _guard(
    () => _method.invokeMethod<void>(
      'releaseFolder',
      <String, String>{'folder': folder},
    ),
  );

  Future<T> _guard<T>(Future<T> Function() block) async {
    try {
      return await block();
    } on PlatformException catch (e) {
      throw BridgeException(e.code, e.message ?? e.code);
    } on MissingPluginException {
      throw const BridgeException(
        'NoHost',
        'This platform has no Python host yet.',
      );
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _progress.close();
  }
}
