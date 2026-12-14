import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../bridge/bridge_client.dart';
import '../bridge/output_sink.dart';
import 'app_info.dart';
import 'app_settings.dart';
import 'update_checker.dart';

/// Tab order: Import is an action (opens a sheet), the other four are pages.
const List<String> kTabLabels = <String>[
  'Import',
  'Files',
  'Metadata',
  'Convert',
  'Settings',
];

const List<String> kImportKinds = <String>[
  'UntitledCharts link',
  'Chart Cyanvas (CC Archive) link',
  '.zip project',
];

const List<String> kDifficulties = <String>[
  'easy',
  'normal',
  'hard',
  'expert',
  'master',
  'append',
];
const List<String> kMvTypes = <String>['ogmv', '2dmv'];
const List<String> kVocalTypes = <String>[
  'sekai',
  'original_song',
  'another_vocal',
];

/// Converter outputs: the labels shown and, in the same order, the ids Python takes.
const List<String> kExportLabels = <String>[
  'SUS',
  'USC',
  'MikuMikuWorld (.mmws)',
  'MMW for Chart Cyanvas (.ccmmws)',
  'MMW for UntitledCharts (.unchmmws)',
  'Next SEKAI LevelData',
  'Chart Cyanvas LevelData',
  'UntitledSekai LevelData',
];
const List<String> kExportIds = <String>[
  'sus',
  'usc',
  'mmws',
  'ccmmws',
  'unchmmws',
  'next_sekai',
  'chart_cyanvas',
  'untitled_sekai',
];

const int kMaxCharts = 6;
const int kMaxMvs = 2;

/// What the controller needs from the widget layer. The shell implements it,
/// so the controller never touches a BuildContext.
abstract interface class HyoshiDialogs {
  Future<bool> confirm({
    required String title,
    required String body,
    required String confirmText,
  });

  Future<void> info({String? title, required String body});

  /// The sheet shown when Compile is pressed. Null = dismissed, otherwise
  /// whether to also build the project zip.
  Future<bool?> compileSheet();

  void toast(String message);
}

/// UI state and actions. Knows nothing about widgets or Python.
class HyoshiController extends ChangeNotifier {
  HyoshiController(this.bridge, this.settings, {this.output}) {
    _progressSub = bridge.progress.listen(_onProgress);
  }

  final BridgeClient bridge;

  /// Moves finished files to the chosen folder. Null = leave them where Python
  /// wrote them (UI-only builds).
  final OutputSink? output;
  final AppSettings settings;
  HyoshiDialogs? dialogs;
  StreamSubscription<String>? _progressSub;

  Map<String, dynamic> project = <String, dynamic>{};
  bool busy = false;
  bool ready = false;

  /// Why the Python core did not start, if it did not.
  String? startupError;
  String status = '';
  bool checkingUpdate = false;

  // Import sheet state lives here so it survives closing the sheet.
  int importKind = 0;
  String importUrl = '';

  // Converter page state; separate from the project.
  String convertPath = '';
  int convertFormat = 0;

  Future<void> start() async {
    try {
      await bridge.start();
      ready = true;
    } catch (e) {
      startupError = '$e';
      status = 'Setup failed';
    }
    await loadNewProject();
    notifyListeners();
  }

  // ---- haptics ----------------------------------------------------------

  int _lastTick = 0;

  /// Short tick for taps, switches and tab changes; silenced by the haptics
  /// setting. Debounced because a tap can reach a handler twice.
  void tick() {
    if (!settings.haptics) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastTick > 80) {
      _lastTick = now;
      HapticFeedback.selectionClick();
    }
  }

  // ---- project data -----------------------------------------------------

  Future<void> loadNewProject() async {
    try {
      final decoded = jsonDecode(await bridge.call('new_project'));
      project = Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      project = <String, dynamic>{
        'jacket': '',
        'track': '',
        'track_pre': '',
        'mvs': <Object?>[],
        'charts': <Object?>[
          <String, Object?>{
            'difficulty': 'master',
            'level': '1',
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
    }
    _normalize();
    notifyListeners();
  }

  /// Text fields edit strings, so keep every editable value a string and make
  /// the lists typed. Python accepts either.
  void _normalize() {
    if (str('identifier').isEmpty) project['identifier'] = newIdentifier();
    for (final chart in charts) {
      chart['level'] = '${chart['level'] ?? 1}';
    }
  }

  List<Map<String, dynamic>> _list(String key) {
    final raw = project[key];
    if (raw is List<Map<String, dynamic>>) return raw;
    final typed = <Map<String, dynamic>>[
      for (final item in (raw as List<dynamic>? ?? const <dynamic>[]))
        Map<String, dynamic>.from(item as Map),
    ];
    project[key] = typed;
    return typed;
  }

  List<Map<String, dynamic>> get charts => _list('charts');
  List<Map<String, dynamic>> get mvs => _list('mvs');
  List<Map<String, dynamic>> get altVocals => _list('alt_vocals');

  String str(String key) => (project[key] ?? '').toString();

  bool flag(String key) => project[key] == true;

  void set(String key, Object? value) {
    project[key] = value;
    notifyListeners();
  }

  /// Change a field of a row in [charts], [mvs] or [altVocals].
  void setRow(Map<String, dynamic> row, String key, Object? value) {
    row[key] = value;
    notifyListeners();
  }

  void addChart() {
    if (charts.length >= kMaxCharts) return;
    final used = charts.map((c) => c['difficulty']).toSet();
    charts.add(<String, dynamic>{
      'difficulty': kDifficulties.firstWhere(
        (d) => !used.contains(d),
        orElse: () => 'master',
      ),
      'level': '1',
      'path': '',
      'lenient': false,
    });
    notifyListeners();
  }

  void removeChart(Map<String, dynamic> row) {
    charts.remove(row);
    notifyListeners();
  }

  void addMv() {
    if (mvs.length >= kMaxMvs) return;
    mvs.add(<String, dynamic>{'kind': kMvTypes[mvs.length % 2], 'path': ''});
    notifyListeners();
  }

  void removeMv(Map<String, dynamic> row) {
    mvs.remove(row);
    notifyListeners();
  }

  void addAltVocal() {
    altVocals.add(<String, dynamic>{
      'name': '',
      'vocals': '',
      'vocal_type': 'original_song',
      'audio': '',
      'preview': '',
      'jacket': '',
    });
    notifyListeners();
  }

  void removeAltVocal(Map<String, dynamic> row) {
    altVocals.remove(row);
    notifyListeners();
  }

  /// Anything filled in? Ask before an import replaces it.
  bool get isDirty {
    for (final key in const <String>[
      'jacket',
      'track',
      'track_pre',
      'title',
      'charter',
      'lyricist',
      'composer',
      'arranger',
      'artist',
      'vocals',
      'collab',
      'original',
      'default_vocal_name',
    ]) {
      if (str(key).trim().isNotEmpty) return true;
    }
    if (mvs.isNotEmpty || altVocals.isNotEmpty) return true;
    return charts.any((c) => '${c['path'] ?? ''}'.isNotEmpty);
  }

  /// Everything required before a compile is meaningful.
  List<String> missingFields() {
    final missing = <String>[];
    void need(bool ok, String label) {
      if (!ok) missing.add(label);
    }

    need(str('jacket').trim().isNotEmpty, 'Jacket (image)');
    need(str('track').trim().isNotEmpty, 'Audio track');
    need(str('track_pre').trim().isNotEmpty, 'Preview audio');
    need(
      charts.any((c) => '${c['path'] ?? ''}'.trim().isNotEmpty),
      'At least one chart file',
    );
    const required = <String, String>{
      'title': 'Title',
      'charter': 'Charter',
      'lyricist': 'Lyricist',
      'composer': 'Composer',
      'arranger': 'Arranger',
      'artist': 'Artist',
      'vocals': 'Vocals',
    };
    required.forEach((key, label) => need(str(key).trim().isNotEmpty, label));
    if (altVocals.isNotEmpty && str('default_vocal_name').trim().isEmpty) {
      missing.add('Default vocal name');
    }
    return missing;
  }

  // ---- file picking -----------------------------------------------------

  Future<String?> pickPath(FileType type) async {
    final file = await FilePicker.pickFile(type: type);
    return file?.path;
  }

  /// Picks a file and hands its path to [onPath].
  Future<void> pick(FileType type, void Function(String path) onPath) async {
    final path = await pickPath(type);
    if (path != null) onPath(path);
  }

  /// Picks the chart file for [row], guesses its difficulty from the file
  /// name, then reads its combo.
  Future<void> pickChart(Map<String, dynamic> row) async {
    final path = await pickPath(FileType.any);
    if (path == null) return;
    row['path'] = path;
    final guess = inferDifficulty(path);
    if (guess != null) row['difficulty'] = guess;
    row['lenient'] = false;
    notifyListeners();
    await checkChart(row);
  }

  Future<void> checkChart(Map<String, dynamic> row, {bool lenient = false}) async {
    String? unsupported;
    String? problem;
    await _run<void>('Reading chart…', () async {
      final r = jsonDecode(
        await bridge.call('check_chart', <Object?>[row['path'], lenient]),
      ) as Map;
      switch (r['status']) {
        case 'ok':
          row['combo'] = '${r['combo']}';
          row['lenient'] = lenient;
        case 'unsupported':
          row['combo'] = '?';
          unsupported = ((r['features'] as List<dynamic>?) ?? const <dynamic>[])
              .take(20)
              .map((f) => '• $f')
              .join('\n');
        default:
          row['combo'] = 'err';
          problem = '${r['message'] ?? 'Could not read this chart.'}';
      }
    });
    notifyListeners();
    if (problem != null) {
      await dialogs?.info(body: problem!);
    } else if (unsupported != null) {
      final go = await dialogs?.confirm(
        title: 'Unsupported chart features',
        body: 'This chart uses features the converter does not support:\n\n'
            '$unsupported\n\nContinue anyway? Unsupported parts are skipped or '
            'replaced with the closest equivalent.',
        confirmText: 'Continue',
      );
      if (go == true) await checkChart(row, lenient: true);
    }
  }

  // ---- converter --------------------------------------------------------

  Future<void> pickConvertChart() => pick(FileType.any, (path) {
    convertPath = path;
    notifyListeners();
  });

  void setConvertFormat(int index) {
    convertFormat = index;
    notifyListeners();
  }

  Future<void> convertChart({bool lenient = false}) async {
    final res = await _run<Map<dynamic, dynamic>>('Converting…', () async {
      final r = jsonDecode(
        await bridge.call('convert_chart', <Object?>[
          convertPath,
          kExportIds[convertFormat],
          lenient,
        ]),
      ) as Map;
      if (r['status'] == 'ok') {
        r['saved'] = await _save(<String>['${r['path']}']);
      }
      return r;
    });
    if (res == null) return;
    switch (res['status']) {
      case 'ok':
        await dialogs?.info(
          body: _savedText((res['saved'] as List<dynamic>).cast<String>()),
        );
      case 'unsupported':
        final features =
            ((res['features'] as List<dynamic>?) ?? const <dynamic>[])
                .take(20)
                .map((f) => '• $f')
                .join('\n');
        final go = await dialogs?.confirm(
          title: 'Unsupported chart features',
          body: 'This chart uses features the converter does not support:\n\n'
              '$features\n\nContinue anyway? Unsupported parts are skipped or '
              'replaced with the closest equivalent.',
          confirmText: 'Continue',
        );
        if (go == true) await convertChart(lenient: true);
      default:
        await dialogs?.info(
          body: '${res['message'] ?? 'Could not read this chart.'}',
        );
    }
  }

  // ---- identifier -------------------------------------------------------

  Future<void> regenerateIdentifier() async {
    String id;
    try {
      final decoded = jsonDecode(await bridge.call('new_uuid')) as Map;
      id = '${decoded['id'] ?? ''}';
      if (id.isEmpty) id = newIdentifier();
    } catch (_) {
      id = newIdentifier();
    }
    set('identifier', id);
  }

  Future<void> copyIdentifier() async {
    await Clipboard.setData(ClipboardData(text: str('identifier')));
    dialogs?.toast('Identifier copied.');
  }

  // ---- running Python ---------------------------------------------------

  void _onProgress(String raw) {
    status = switch (raw) {
      final s when s.startsWith('ffmpeg wav:') || s.startsWith('ACB:') =>
        'Packing ACB audio…',
      final s when s.startsWith('ffmpeg m1v:') ||
          s.startsWith('USM:') ||
          s.contains('live/2dmode') =>
        'Processing video…',
      final s when s.contains('] jacket') => 'Processing jacket…',
      final s when s.contains('music_score') => 'Preparing music scores…',
      final s when s.contains('music/') => 'Packing music…',
      final s when s.startsWith('packing ') => 'Packing chart bundle…',
      final s when s.startsWith('preparing charts') => 'Preparing charts…',
      _ => raw,
    };
    notifyListeners();
  }

  /// Locks the app behind the progress dialog while [block] runs. Returns
  /// null if it threw (after telling the user why).
  Future<T?> _run<T>(String label, Future<T> Function() block) async {
    if (busy) return null;
    busy = true;
    status = label;
    notifyListeners();
    T? result;
    String? failure;
    try {
      result = await block();
    } catch (e) {
      failure = e.toString();
    } finally {
      busy = false;
      status = '';
      notifyListeners();
    }
    if (failure != null) await dialogs?.info(body: failure);
    return result;
  }

  List<String> _errors(Map<dynamic, dynamic> res) =>
      ((res['errors'] as List<dynamic>?) ?? const <dynamic>[])
          .map((e) => '$e')
          .toList();

  Future<void> _showErrors(List<String> errors) =>
      dialogs?.info(
        title: 'Cannot build',
        body: errors.map((e) => '• $e').join('\n'),
      ) ??
      Future<void>.value();

  /// Moves Python's output files to the chosen folder; returns where each
  /// one ended up.
  Future<List<String>> _save(List<String> files) async {
    final sink = output;
    if (sink == null) return files;
    return <String>[
      for (final file in files) await sink.save(file, settings.outputDir),
    ];
  }

  String _savedText(List<String> files, {String? identifier}) =>
      'Saved:\n${files.join('\n')}'
      '${identifier == null ? '' : '\n\nIdentifier (keep it to update this chart later):\n$identifier'}';

  Future<void> buildZip() async {
    final res = await _run<Map<dynamic, dynamic>>('Building project zip…', () async {
      return jsonDecode(
        await bridge.call('build_zip', <Object?>[project]),
      ) as Map;
    });
    if (res == null) return;
    final errors = _errors(res);
    if (errors.isNotEmpty) return _showErrors(errors);
    final saved = await _run<List<String>>(
      'Saving…',
      () => _save(<String>['${res['path']}']),
    );
    if (saved != null) await dialogs?.info(body: _savedText(saved));
  }

  Future<void> compile({required bool alsoZip}) async {
    final out = await _run<({List<String> errors, String text})>('Compiling…', () async {
      final r = jsonDecode(
        await bridge.call('compile_chart', <Object?>[project]),
      ) as Map;
      final errors = _errors(r);
      if (errors.isNotEmpty) return (errors: errors, text: '');
      final parts = <String>[
        _savedText(
          await _save(
            ((r['outputs'] as List<dynamic>?) ?? const <dynamic>[])
                .map((e) => '$e')
                .toList(),
          ),
          identifier: '${r['identifier'] ?? str('identifier')}',
        ),
      ];
      if (alsoZip) {
        final z = jsonDecode(
          await bridge.call('build_zip', <Object?>[project]),
        ) as Map;
        final zipErrors = _errors(z);
        if (zipErrors.isNotEmpty) return (errors: zipErrors, text: '');
        parts.add(_savedText(await _save(<String>['${z['path']}'])));
      }
      return (errors: <String>[], text: parts.join('\n\n'));
    });
    if (out == null) return;
    if (out.errors.isNotEmpty) return _showErrors(out.errors);
    if (settings.autoCopyId) {
      await Clipboard.setData(ClipboardData(text: str('identifier')));
    }
    await dialogs?.info(body: out.text);
  }

  /// The Compile button: explains what's missing, or opens the compile sheet.
  Future<void> onCompilePressed() async {
    if (!ready) {
      await dialogs?.info(
        body: startupError == null
            ? 'Still starting up, give it a few seconds.'
            : 'The Python core did not start:\n\n$startupError',
      );
      return;
    }
    final why = missingFields();
    if (why.isNotEmpty) return _showErrors(why);
    final alsoZip = await dialogs?.compileSheet();
    if (alsoZip != null) await compile(alsoZip: alsoZip);
  }

  // ---- import -----------------------------------------------------------

  /// [closeSheet] is called once the import is going ahead (after the
  /// overwrite confirmation, if one was needed).
  Future<void> requestImport({required VoidCallback closeSheet}) async {
    if (isDirty) {
      final ok = await dialogs?.confirm(
            title: 'Overwrite everything?',
            body: "Importing replaces every field, file and chart you have "
                "filled in. This can't be undone.",
            confirmText: 'Overwrite',
          ) ??
          false;
      if (!ok) return;
    }
    closeSheet();
    if (importKind == 2) {
      await _importZip();
    } else {
      await _importLink();
    }
  }

  Future<void> _importLink() async {
    final site = importKind == 0 ? 'untitledcharts' : 'ccarchive';
    final link = importUrl.trim();
    final message = await _run<String>('Importing…', () async {
      final json = await bridge.call('import_level', <Object?>[site, link]);
      final text = _loadImported(json, 'Imported from $site.');
      importUrl = '';
      return text;
    });
    if (message != null) await dialogs?.info(body: message);
  }

  Future<void> _importZip() async {
    final path = await pickPath(FileType.any);
    if (path == null) return;
    final message = await _run<String>('Importing zip…', () async {
      final json = await bridge.call('import_zip', <Object?>[path]);
      return _loadImported(json, 'Imported the project zip.');
    });
    if (message != null) await dialogs?.info(body: message);
  }

  String _loadImported(String json, String lead) {
    final decoded = Map<String, dynamic>.from(jsonDecode(json) as Map);
    final notes = decoded.remove('_notes') as Map?;
    project = decoded;
    _normalize();
    notifyListeners();
    for (final row in charts) {
      if ('${row['path'] ?? ''}'.isNotEmpty) unawaited(_checkQuiet(row));
    }
    final text = StringBuffer(lead);
    if (notes?['preview_cut'] == true) {
      text.write('\n\nPreview cut to the first 45 s; replace it if you like.');
    }
    text.write(
      '\n\nCheck difficulty/level, then fill in the remaining required '
      'metadata (Lyricist, Composer, Arranger, Vocals).',
    );
    return text.toString();
  }

  /// Imports are always lenient, so re-read the combo without prompting.
  Future<void> _checkQuiet(Map<String, dynamic> row) async {
    try {
      final r = jsonDecode(
        await bridge.call('check_chart', <Object?>[row['path'], true]),
      ) as Map;
      row['combo'] = r['status'] == 'ok' ? '${r['combo']}' : 'err';
    } catch (_) {
      row['combo'] = 'err';
    }
    notifyListeners();
  }

  // ---- project / settings actions ---------------------------------------

  Future<void> onNewProject() async {
    final ok = await dialogs?.confirm(
          title: 'Start a new project?',
          body: 'This clears every field, file and chart.',
          confirmText: 'Clear',
        ) ??
        false;
    if (!ok) return;
    await loadNewProject();
    dialogs?.toast('New project.');
  }

  static String describeOutputFolder(String dir) {
    if (dir.trim().isEmpty) return 'Downloads/GS6Charts';
    // Desktop folders are plain paths; only Android has storage-framework URIs.
    if (!dir.startsWith('content:')) return dir;
    final tail = Uri.decodeFull(dir).split('tree/').last;
    final name = tail.replaceFirst(RegExp(r'^[^:/]*:'), '');
    return name.isEmpty ? 'Selected folder' : name;
  }

  Future<void> pickOutputFolder() async {
    try {
      final uri = await FilePicker.pickDirectory();
      if (uri == null) return;
      await output?.grantFolder(uri.toString(), settings.outputDir);
      settings.outputDir = uri.toString();
      await dialogs?.info(
        body: 'Charts and zips will be saved to '
            '${describeOutputFolder(settings.outputDir)}.',
      );
    } catch (e) {
      await dialogs?.info(body: "Couldn't use that folder: $e");
    }
  }

  void resetOutputFolder() {
    final previous = settings.outputDir;
    settings.outputDir = '';
    if (previous.isNotEmpty) unawaited(output?.releaseFolder(previous));
  }

  // ---- updates ----------------------------------------------------------

  Future<void> checkForUpdate({required bool manual}) async {
    if (checkingUpdate) return;
    checkingUpdate = true;
    notifyListeners();
    String? tag;
    Object? failure;
    try {
      tag = await UpdateChecker.fetchLatestTag(
        includeUnstable: settings.updateChannel == 1,
      );
    } catch (e) {
      failure = e;
    }
    checkingUpdate = false;
    notifyListeners();
    if (tag == null) {
      if (manual) {
        await dialogs?.info(body: "Couldn't check for updates: $failure");
      }
      return;
    }
    if (UpdateChecker.isNewer(tag, kAppVersion)) {
      final unstable = UpdateChecker.isUnstable(tag);
      final go = await dialogs?.confirm(
            title: 'Update available',
            body: 'Version $tag is out${unstable ? ' (pre-release)' : ''} '
                '(you have $kAppVersion).\n\nOpen the release page in your '
                'browser to download it?',
            confirmText: 'Update',
          ) ??
          false;
      if (go) await _openRelease(tag);
    } else if (manual) {
      await dialogs?.info(body: "You're up to date ($kAppVersion).");
    }
  }

  Future<void> _openRelease(String tag) async {
    if (UpdateChecker.isUnstable(tag)) {
      final go = await dialogs?.confirm(
            title: 'Unstable build',
            body: '$tag is a pre-release (alpha, beta, preview or release '
                'candidate). It may not be stable, and things are subject to '
                'change.\n\nOpen it anyway?',
            confirmText: 'Open anyway',
          ) ??
          false;
      if (!go) return;
    }
    await launchUrl(
      Uri.parse(UpdateChecker.releaseUrl(tag)),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  void dispose() {
    _progressSub?.cancel();
    super.dispose();
  }
}

/// Guess the difficulty from a clearly labelled chart file name
/// (e.g. `master.sus`).
String? inferDifficulty(String path) {
  final name = path.split(RegExp(r'[\\/]')).last.toLowerCase();
  final dot = name.lastIndexOf('.');
  final stem = (dot < 0 ? name : name.substring(0, dot)).trim();
  for (final d in kDifficulties) {
    if (stem == d) return d;
    if (stem.startsWith(d) &&
        stem.length > d.length &&
        '-_. ('.contains(stem[d.length])) {
      return d;
    }
  }
  return null;
}
