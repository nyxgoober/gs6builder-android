import 'dart:io';

/// Where finished files go. Python writes them to a scratch folder; the host
/// moves them to the folder the user chose, because only the host can write
/// there (on Android that is the storage framework, not a path).
abstract interface class OutputSink {
  /// Stores the file at [path] in [folder] (empty = the default) and returns
  /// where it ended up, for display.
  Future<String> save(String path, String folder);

  /// A folder was just picked; keep access to it, and drop [previous].
  Future<void> grantFolder(String folder, String previous);

  Future<void> releaseFolder(String folder);
}

/// Desktop: [folder] is a plain directory; the default is `~/Downloads/GS6Charts`.
class DirectoryOutputSink implements OutputSink {
  DirectoryOutputSink({Map<String, String>? environment, bool? isWindows})
    : _env = environment ?? Platform.environment,
      _windows = isWindows ?? Platform.isWindows;

  final Map<String, String> _env;
  final bool _windows;

  String get _sep => _windows ? '\\' : '/';

  String get defaultFolder {
    final home = _env['USERPROFILE'] ?? _env['HOME'] ?? '.';
    return '$home${_sep}Downloads${_sep}GS6Charts';
  }

  @override
  Future<String> save(String path, String folder) async {
    final dir = Directory(folder.trim().isEmpty ? defaultFolder : folder);
    await dir.create(recursive: true);
    final name = path.split(RegExp(r'[\\/]')).last;
    final target = await _unique(dir.path, name);
    await File(path).copy(target);
    return target;
  }

  /// Never overwrite: `name (1).ext`, `name (2).ext`, like the Android storage
  /// framework does.
  Future<String> _unique(String dir, String name) async {
    var candidate = '$dir$_sep$name';
    if (!await File(candidate).exists()) return candidate;
    final dot = name.indexOf('.');
    final stem = dot <= 0 ? name : name.substring(0, dot);
    final ext = dot <= 0 ? '' : name.substring(dot);
    for (var n = 1;; n++) {
      candidate = '$dir$_sep$stem ($n)$ext';
      if (!await File(candidate).exists()) return candidate;
    }
  }

  @override
  Future<void> grantFolder(String folder, String previous) async {}

  @override
  Future<void> releaseFolder(String folder) async {}
}
