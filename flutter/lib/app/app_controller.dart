import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../bridge/bridge_client.dart';

/// UI state for the mobile app. Knows nothing about Dart widgets or Python.
class HyoshiController extends ChangeNotifier {
  HyoshiController(this.bridge) {
    _progressSub = bridge.progress.listen((message) {
      status = message;
      notifyListeners();
    });
  }

  final BridgeClient bridge;
  StreamSubscription<String>? _progressSub;

  Map<String, dynamic> project = <String, dynamic>{};
  bool busy = false;
  String status = '';
  String? error;

  final Map<String, Object?> _settings = <String, Object?>{
    'theme_mode': 0,
    'monet': false,
    'seed_color': 0,
    'font_choice': 0,
    'glass_bar': true,
    'amoled': false,
    'haptics': true,
    'auto_copy_id': true,
    'output_dir': '',
    'update_check': true,
    'update_channel': 0,
    'dev_mode': false,
  };

  Future<void> start() async {
    await loadNewProject();
  }

  Future<void> loadNewProject() async {
    final decoded = jsonDecode(await bridge.call('new_project'));
    project = Map<String, dynamic>.from(decoded as Map);
    notifyListeners();
  }

  String str(String key) => (project[key] ?? '').toString();

  int number(String key) => (project[key] as num?)?.toInt() ?? 0;

  bool flag(String key) => project[key] == true;

  void set(String key, Object? value) {
    project[key] = value;
    notifyListeners();
  }

  void setNumberText(String key, String value) {
    project[key] = int.tryParse(value.trim()) ?? 0;
    notifyListeners();
  }

  List<dynamic> get charts =>
      (project['charts'] as List<dynamic>?) ?? <dynamic>[];

  void addChart() {
    charts.add(<String, Object?>{
      'difficulty': 'normal',
      'level': 1,
      'path': '',
      'lenient': false,
    });
    notifyListeners();
  }

  void removeChart(int index) {
    charts.removeAt(index);
    notifyListeners();
  }

  void setChart(int index, String key, Object? value) {
    (charts[index] as Map)[key] = value;
    notifyListeners();
  }

  List<dynamic> get mvs => (project['mvs'] as List<dynamic>?) ?? <dynamic>[];

  void addMv() {
    mvs.add(<String, Object?>{'kind': 'ogmv', 'path': ''});
    notifyListeners();
  }

  void removeMv(int index) {
    mvs.removeAt(index);
    notifyListeners();
  }

  void setMv(int index, String key, Object? value) {
    (mvs[index] as Map)[key] = value;
    notifyListeners();
  }

  List<dynamic> get altVocals =>
      (project['alt_vocals'] as List<dynamic>?) ?? <dynamic>[];

  void addAltVocal() {
    altVocals.add(<String, Object?>{
      'name': '',
      'vocals': '',
      'vocal_type': 'original_song',
      'audio': '',
      'preview': '',
      'jacket': '',
    });
    notifyListeners();
  }

  void removeAltVocal(int index) {
    altVocals.removeAt(index);
    notifyListeners();
  }

  void setAltVocal(int index, String key, Object? value) {
    (altVocals[index] as Map)[key] = value;
    notifyListeners();
  }

  /// Fields the Python core needs before a compile makes sense.
  List<String> get missingFields {
    final missing = <String>[];
    if (str('title').trim().isEmpty) missing.add('Title');
    if (str('jacket').isEmpty) missing.add('Jacket');
    if (str('track').isEmpty) missing.add('Track');
    if (charts.isEmpty ||
        charts.every((row) => '${(row as Map)['path'] ?? ''}'.isEmpty)) {
      missing.add('At least one chart');
    }
    if (str('identifier').trim().isEmpty) missing.add('Identifier');
    return missing;
  }

  bool get ready => str('title').trim().isNotEmpty && str('track').isNotEmpty;

  Future<void> regenerateIdentifier() async {
    final decoded = jsonDecode(await bridge.call('new_uuid'));
    set('identifier', (decoded as Map)['id'] ?? '');
  }

  /// Debounced feedback for taps and switches, gated by the haptics setting.
  Future<void> tick() async {
    if (setting<bool>('haptics', true)) {
      await HapticFeedback.selectionClick();
    }
  }

  T setting<T>(String key, T fallback) {
    final value = _settings[key];
    return value is T ? value : fallback;
  }

  void setSetting(String key, Object? value) {
    _settings[key] = value;
    notifyListeners();
  }

  Future<void> run(String method) async {
    if (busy) return;
    busy = true;
    status = 'Starting…';
    error = null;
    notifyListeners();
    try {
      await bridge.call(method, <Object?>[jsonEncode(project)]);
    } catch (e) {
      error = e.toString();
    } finally {
      busy = false;
      status = '';
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _progressSub?.cancel();
    super.dispose();
  }
}
