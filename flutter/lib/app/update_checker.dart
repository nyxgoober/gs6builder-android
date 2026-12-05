import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'app_info.dart';

/// Reads the newest release tag from the repo's public Atom feed.
abstract final class UpdateChecker {
  static Future<String> fetchLatestTag({required bool includeUnstable}) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(
        Uri.parse('https://github.com/$kRepo/releases.atom'),
      );
      final response = await request.close();
      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      final body = await response.transform(utf8.decoder).join();
      final tags = RegExp(r'/releases/tag/([^"<\s]+)')
          .allMatches(body)
          .map((m) => Uri.decodeComponent(m.group(1)!));
      for (final tag in tags) {
        if (_numbers(tag).isEmpty) continue;
        if (includeUnstable || !isUnstable(tag)) return tag;
      }
      throw const FormatException('No releases found');
    } finally {
      client.close();
    }
  }

  static String releaseUrl(String tag) =>
      'https://github.com/$kRepo/releases/tag/$tag';

  static List<int> _numbers(String version) {
    final core = version.split(RegExp(r'[-+]')).first;
    return RegExp(r'\d+').allMatches(core).map((m) => int.parse(m[0]!)).toList();
  }

  static String _suffix(String version) {
    final i = version.indexOf('-');
    return i < 0 ? '' : version.substring(i + 1).toLowerCase();
  }

  /// alpha, beta, preview and release-candidate tags.
  static bool isUnstable(String tag) {
    final s = _suffix(tag);
    return s.contains('alpha') ||
        s.contains('beta') ||
        s.contains('pre') ||
        s.contains('rc');
  }

  static bool isNewer(String latest, String current) {
    final a = _numbers(latest);
    final b = _numbers(current);
    for (var i = 0; i < math.max(a.length, b.length); i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x != y) return x > y;
    }
    return isUnstable(current) && !isUnstable(latest);
  }
}
