import 'dart:async';
import 'dart:convert';
import 'dart:math';

/// The Python core answered with an error, or stopped answering.
class BridgeException implements Exception {
  const BridgeException(this.type, this.message);

  /// The Python exception class (`ValueError`, ...), or a transport code.
  final String type;
  final String message;

  /// Shown to the user as is, like the old app showed `e.message`.
  @override
  String toString() => message;
}

/// Transport used by the UI to reach the Python core.
///
/// Both implementations speak the JSON-lines protocol in
/// `core/hyoshi/bridge.py`: [StdioBridgeClient] to a `python -m hyoshi` child
/// process on desktop, [ChannelHost] to Chaquopy on Android. The UI only
/// depends on this interface.
abstract class BridgeClient {
  /// Progress lines of the call that is running, as Python reports them.
  Stream<String> get progress;

  /// Starts the backend. Throws a [BridgeException] that says what is missing.
  Future<void> start();

  /// Calls a method of `hyoshi.service.Service` and returns its result as JSON
  /// text. Throws a [BridgeException] if Python raised.
  Future<String> call(String method, [List<Object?> params = const <Object?>[]]);

  void dispose();
}

/// One line of the protocol, either direction's reply side.
class BridgeMessage {
  const BridgeMessage._({this.id, this.progress, this.result, this.error});

  final int? id;

  /// Set for a progress event.
  final String? progress;

  /// Set for a successful reply (may legitimately be `null`).
  final Object? result;

  /// Set for a failed reply.
  final BridgeException? error;

  bool get isProgress => progress != null;
  bool get isError => error != null;

  /// Null if [line] is not a protocol message (stray output, a blank line).
  static BridgeMessage? parse(String line) {
    final Object? decoded;
    try {
      decoded = jsonDecode(line);
    } on FormatException {
      return null;
    }
    if (decoded is! Map<String, dynamic>) return null;
    final id = decoded['id'];
    final messageId = id is int ? id : null;
    if (decoded.containsKey('progress')) {
      return BridgeMessage._(id: messageId, progress: '${decoded['progress']}');
    }
    final error = decoded['error'];
    if (error is Map<String, dynamic>) {
      return BridgeMessage._(
        id: messageId,
        error: BridgeException(
          '${error['type'] ?? 'Error'}',
          '${error['message'] ?? 'Unknown error'}',
        ),
      );
    }
    if (decoded.containsKey('result')) {
      return BridgeMessage._(id: messageId, result: decoded['result']);
    }
    return null;
  }
}

String encodeBridgeRequest(int id, String method, List<Object?> params) =>
    jsonEncode(<String, Object?>{'id': id, 'method': method, 'params': params});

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
