import 'dart:io';

import 'bridge_types.dart';

/// How to start the desktop Python core.
///
/// A release build carries its own interpreter, next to the executable
/// (`tool/bundle_desktop_python.py` puts it there)::
///
///     python/  python-packages/  core/
///
/// From source (`flutter run`) there is no bundle, so the core is found in the
/// repository and Python comes from `HYOSHI_PYTHON` or `PATH`; install what it
/// needs with `pip install -r core/requirements/desktop.txt` and run
/// `./sync.sh` once.
///
/// Environment overrides: `HYOSHI_PYTHON`, `HYOSHI_CORE`. Python itself reads
/// `HYOSHI_FFMPEG`, `HYOSHI_BASES` and `HYOSHI_DATA_DIR`.
class PythonRuntime {
  const PythonRuntime({
    required this.executable,
    required this.arguments,
    required this.environment,
    this.workingDirectory,
  });

  final String executable;
  final List<String> arguments;
  final Map<String, String> environment;
  final String? workingDirectory;

  static const List<String> _args = <String>['-X', 'utf8', '-u', '-m', 'hyoshi'];

  /// Throws a [BridgeException] that says what to install if nothing is found.
  static PythonRuntime discover({
    Map<String, String>? environment,
    String? appExecutable,
    String? currentDirectory,
    bool? isWindows,
  }) {
    final env = environment ?? Platform.environment;
    final windows = isWindows ?? Platform.isWindows;
    final appDir = _parent(appExecutable ?? Platform.resolvedExecutable);
    final cwd = currentDirectory ?? Directory.current.path;

    final bundledPython = _join(<String>[
      appDir,
      'python',
      if (windows) 'python.exe' else ...<String>['bin', 'python3'],
    ]);
    final bundledCore = _join(<String>[appDir, 'core']);
    final bundledPackages = _join(<String>[appDir, 'python-packages']);

    final overridePython = env['HYOSHI_PYTHON'];
    final overrideCore = env['HYOSHI_CORE'];
    final bundled = File(bundledPython).existsSync() &&
        File(_join(<String>[bundledCore, 'hyoshi', '__init__.py'])).existsSync();

    final String python;
    final String core;
    final List<String> extraPath = <String>[];
    if (overridePython == null && overrideCore == null && bundled) {
      python = bundledPython;
      core = bundledCore;
      extraPath.add(bundledPackages);
    } else {
      final found = overridePython ??
          _which('python3', env, windows) ??
          _which('python', env, windows);
      final foundCore = overrideCore ??
          _findCore(cwd, windows) ??
          _findCore(appDir, windows);
      if (found == null) {
        throw const BridgeException(
          'PythonNotFound',
          'Python 3.10 or newer was not found. Install it, or set HYOSHI_PYTHON '
              'to the interpreter that has the packages from '
              'core/requirements/desktop.txt.',
        );
      }
      if (foundCore == null) {
        throw const BridgeException(
          'CoreNotFound',
          'The Python core (the repository\'s core/ folder) was not found. Run '
              'the app from the repository, or set HYOSHI_CORE.',
        );
      }
      python = found;
      core = foundCore;
    }

    final separator = windows ? ';' : ':';
    final pythonPath = <String>[core, ...extraPath, if (env['PYTHONPATH'] case final p?) p];
    return PythonRuntime(
      executable: python,
      arguments: _args,
      workingDirectory: core,
      environment: <String, String>{
        'PYTHONPATH': pythonPath.join(separator),
        'PYTHONUTF8': '1',
        'PYTHONUNBUFFERED': '1',
        // The bundle may sit somewhere read-only, and its packages are the only ones wanted.
        if (extraPath.isNotEmpty) ...<String, String>{
          'PYTHONDONTWRITEBYTECODE': '1',
          'PYTHONNOUSERSITE': '1',
        },
      },
    );
  }

  static String _parent(String path) {
    final cut = path.lastIndexOf(RegExp(r'[\\/]'));
    return cut <= 0 ? '.' : path.substring(0, cut);
  }

  static String _join(List<String> parts) =>
      parts.join(Platform.isWindows ? '\\' : '/');

  static String? _findCore(String start, bool windows) {
    var dir = start;
    for (var i = 0; i < 8; i++) {
      final candidate = _join(<String>[dir, 'core']);
      if (File(_join(<String>[candidate, 'hyoshi', '__init__.py'])).existsSync()) {
        return candidate;
      }
      final up = _parent(dir);
      if (up == dir || up == '.') break;
      dir = up;
    }
    return null;
  }

  static String? _which(String name, Map<String, String> env, bool windows) {
    final path = env['PATH'] ?? env['Path'] ?? '';
    for (final dir in path.split(windows ? ';' : ':')) {
      if (dir.isEmpty) continue;
      final candidate = '$dir${windows ? '\\' : '/'}$name${windows ? '.exe' : ''}';
      if (File(candidate).existsSync()) return candidate;
    }
    return null;
  }
}
