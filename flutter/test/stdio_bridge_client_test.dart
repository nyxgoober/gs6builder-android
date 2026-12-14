import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hyoshi/bridge/bridge_types.dart';
import 'package:hyoshi/bridge/output_sink.dart';
import 'package:hyoshi/bridge/python_runtime.dart';
import 'package:hyoshi/bridge/stdio_bridge_client.dart';

StdioBridgeClient fakeCore() => StdioBridgeClient(
  resolve: () => PythonRuntime(
    executable: Platform.isWindows ? 'python' : 'python3',
    arguments: <String>['-u', 'test/fixtures/fake_core.py'],
    environment: const <String, String>{'PYTHONUTF8': '1'},
  ),
);

void main() {
  group('StdioBridgeClient', () {
    late StdioBridgeClient client;

    setUp(() async {
      client = fakeCore();
      await client.start();
    });

    tearDown(() => client.dispose());

    test('returns results as JSON text, ignoring stray output', () async {
      final reply = await client.call('echo', <Object?>['テスト', 3]);
      expect(jsonDecode(reply), <Object?>['テスト', 3]);
    });

    test('streams progress while a call runs', () async {
      final seen = <String>[];
      final sub = client.progress.listen(seen.add);
      expect(jsonDecode(await client.call('work')), 'done');
      await sub.cancel();
      expect(seen, <String>['step 1', 'step 2']);
    });

    test('turns a Python error into a BridgeException', () async {
      await expectLater(
        client.call('fail'),
        throwsA(
          isA<BridgeException>()
              .having((e) => e.type, 'type', 'ValueError')
              .having((e) => e.toString(), 'message', 'bad input'),
        ),
      );
    });

    test('reports a dead process with its stderr instead of hanging', () async {
      await expectLater(
        client.call('die'),
        throwsA(
          isA<BridgeException>()
              .having((e) => e.type, 'type', 'PythonExited')
              .having((e) => e.message, 'message', contains('something broke')),
        ),
      );
      await expectLater(client.call('echo'), throwsA(isA<BridgeException>()));
    });
  });

  test('a missing interpreter is a readable error', () async {
    final client = StdioBridgeClient(
      resolve: () => const PythonRuntime(
        executable: '/definitely/not/python',
        arguments: <String>[],
        environment: <String, String>{},
      ),
    );
    await expectLater(client.start(), throwsA(isA<BridgeException>()));
  });

  group('BridgeMessage.parse', () {
    test('tells progress, results and errors apart', () {
      expect(BridgeMessage.parse('{"id":1,"progress":"x"}')!.progress, 'x');
      expect(BridgeMessage.parse('{"id":1,"result":null}')!.isError, isFalse);
      expect(
        BridgeMessage.parse('{"id":1,"error":{"type":"A","message":"b"}}')!.error!.message,
        'b',
      );
    });

    test('ignores anything that is not protocol', () {
      expect(BridgeMessage.parse('hello'), isNull);
      expect(BridgeMessage.parse('[1,2]'), isNull);
      expect(BridgeMessage.parse('{"id":1}'), isNull);
    });
  });

  group('DirectoryOutputSink', () {
    test('copies into the folder and never overwrites', () async {
      final dir = await Directory.systemTemp.createTemp('hyoshi_sink');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/a.chart.gs6')..writeAsStringSync('x');
      final sink = DirectoryOutputSink(environment: <String, String>{'HOME': dir.path});
      final first = await sink.save(file.path, '${dir.path}/out');
      final second = await sink.save(file.path, '${dir.path}/out');
      expect(first, endsWith('a.chart.gs6'));
      expect(second, endsWith('a (1).chart.gs6'));
      expect(File(second).readAsStringSync(), 'x');
    });
  });
}
