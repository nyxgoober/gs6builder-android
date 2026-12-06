import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App preferences, persisted with the same keys as `AppSettings.kt` so they
/// survive the move from the Compose app.
class AppSettings extends ChangeNotifier {
  AppSettings._(this._prefs);

  final SharedPreferences _prefs;

  static Future<AppSettings> load() async =>
      AppSettings._(await SharedPreferences.getInstance());

  int _int(String key, int fallback) => _prefs.getInt(key) ?? fallback;
  bool _bool(String key, bool fallback) => _prefs.getBool(key) ?? fallback;
  String _string(String key, String fallback) =>
      _prefs.getString(key) ?? fallback;

  void _putInt(String key, int value) {
    _prefs.setInt(key, value);
    notifyListeners();
  }

  void _putBool(String key, bool value) {
    _prefs.setBool(key, value);
    notifyListeners();
  }

  void _putString(String key, String value) {
    _prefs.setString(key, value);
    notifyListeners();
  }

  /// 0 = follow system, 1 = light, 2 = dark.
  int get themeMode => _int('theme_mode', 0);
  set themeMode(int value) => _putInt('theme_mode', value);

  bool get monet => _bool('monet', false);
  set monet(bool value) => _putBool('monet', value);

  /// 0 = Intern (default), 1 = Inter, 2 = System.
  int get fontChoice => _int('font_choice', 0);
  set fontChoice(int value) => _putInt('font_choice', value);

  /// 0 = Material, 1 = Liquid glass (glass sections, buttons and chrome).
  int get uiMode => _int('ui_mode', 0);
  set uiMode(int value) => _putInt('ui_mode', value);

  bool get liquid => uiMode == 1;

  bool get glassBar => _bool('glass_bar', true);
  set glassBar(bool value) => _putBool('glass_bar', value);

  /// Pure black surfaces in the dark theme.
  bool get amoled => _bool('amoled', false);
  set amoled(bool value) => _putBool('amoled', value);

  /// 0 = default scheme, otherwise the ARGB seed the scheme is generated from.
  int get seedColor => _int('seed_color', 0);
  set seedColor(int value) => _putInt('seed_color', value);

  bool get haptics => _bool('haptics', true);
  set haptics(bool value) => _putBool('haptics', value);

  bool get autoCopyId => _bool('auto_copy_id', true);
  set autoCopyId(bool value) => _putBool('auto_copy_id', value);

  /// Folder tree URI compiled charts are saved to; empty = Downloads/GS6Charts.
  String get outputDir => _string('output_dir', '');
  set outputDir(String value) => _putString('output_dir', value);

  bool get updateCheck => _bool('update_check', true);
  set updateCheck(bool value) => _putBool('update_check', value);

  /// 0 = Release (stable only), 1 = Preview (also alpha/beta/pre/rc).
  int get updateChannel => _int('update_channel', 0);
  set updateChannel(int value) => _putInt('update_channel', value);
}
