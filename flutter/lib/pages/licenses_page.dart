import 'package:flutter/foundation.dart'
    show
        LicenseEntry,
        LicenseEntryWithLineBreaks,
        LicenseParagraph,
        LicenseRegistry;
import 'package:material_ui/material_ui.dart';

import '../app/app_info.dart';
import '../app/popups.dart';
import '../app/python_licenses.dart';
import '../glass/glass.dart';
import '../widgets/m_kit.dart';

/// The groups shown on the licenses page, in display order.
enum LicenseGroup { backend, runtime, frontend, utilities, libraries, other }

String _groupLabel(LicenseGroup group) => switch (group) {
  LicenseGroup.backend => 'Backend',
  LicenseGroup.runtime => 'Runtime',
  LicenseGroup.frontend => 'Frontend',
  LicenseGroup.utilities => 'Utilities',
  LicenseGroup.libraries => 'Libraries',
  LicenseGroup.other => 'Other',
};

IconData _groupIcon(LicenseGroup group) => switch (group) {
  LicenseGroup.backend => Icons.terminal,
  LicenseGroup.runtime => Icons.memory,
  LicenseGroup.frontend => Icons.layers_outlined,
  LicenseGroup.utilities => Icons.build_outlined,
  LicenseGroup.libraries => Icons.account_tree_outlined,
  LicenseGroup.other => Icons.more_horiz,
};

/// Known packages are placed in the group that describes what they do here;
/// the rest are matched by name and then fall back to Other.
final Map<String, LicenseGroup> _known = <String, LicenseGroup>{
  'flutter': LicenseGroup.frontend,
  'sky_engine': LicenseGroup.frontend,
  'material_ui': LicenseGroup.frontend,
  'liquid_glass_widgets': LicenseGroup.frontend,
  'dynamic_color': LicenseGroup.frontend,
  'cupertino_ui': LicenseGroup.frontend,
  'shared_preferences': LicenseGroup.utilities,
  'shared_preferences_android': LicenseGroup.utilities,
  'shared_preferences_platform_interface': LicenseGroup.utilities,
  'path_provider': LicenseGroup.utilities,
  'path_provider_android': LicenseGroup.utilities,
  'path_provider_platform_interface': LicenseGroup.utilities,
  'file_picker': LicenseGroup.utilities,
  'file_picker_android': LicenseGroup.utilities,
  'url_launcher': LicenseGroup.utilities,
  'url_launcher_android': LicenseGroup.utilities,
  'url_launcher_platform_interface': LicenseGroup.utilities,
  'async': LicenseGroup.libraries,
  'collection': LicenseGroup.libraries,
  'meta': LicenseGroup.libraries,
  'path': LicenseGroup.libraries,
  'ffi': LicenseGroup.libraries,
  'intl': LicenseGroup.libraries,
  'http': LicenseGroup.libraries,
  'characters': LicenseGroup.libraries,
  'typed_data': LicenseGroup.libraries,
  'vector_graphics': LicenseGroup.libraries,
  'Mornye (liquid glass components)': LicenseGroup.frontend,
  'Inter (font)': LicenseGroup.frontend,
  'Intern (font)': LicenseGroup.frontend,
  // The Python backend and the native tools it runs.
  for (final name in kPythonLicensePackages) name: LicenseGroup.backend,
  // What runs the backend, as opposed to what it imports. These come after the
  // loop above so that they replace its entries.
  'Chaquopy': LicenseGroup.runtime,
  'FFmpeg (Android)': LicenseGroup.runtime,
  'FFmpeg (desktop)': LicenseGroup.runtime,
  'Python (CPython)': LicenseGroup.runtime,
  'python-build-standalone': LicenseGroup.runtime,
};

LicenseGroup _groupFor(Iterable<String> packages) {
  for (final package in packages) {
    final known = _known[package];
    if (known != null) return known;
  }
  for (final package in packages) {
    final name = package.toLowerCase();
    if (name.contains('picker') ||
        name.contains('launcher') ||
        name.contains('permission') ||
        name.contains('storage') ||
        name.contains('preference') ||
        name.contains('provider') ||
        name.contains('sqlite')) {
      return LicenseGroup.utilities;
    }
    if (name.contains('ui') || name.contains('flutter')) {
      return LicenseGroup.frontend;
    }
  }
  return LicenseGroup.other;
}

class _Entry {
  _Entry(this.package, this.license) : summary = _summaryOf(license);

  final String package;
  final LicenseEntry license;

  /// A short snippet taken from the raw license text when the registry loads.
  /// Reading [LicenseEntry.paragraphs] parses the whole license and is far too
  /// expensive to do for every row, so it is only done when one is opened.
  final String summary;

  List<LicenseParagraph>? _paragraphs;

  /// Parsed on first tap, then kept so opening the same license again is free.
  List<LicenseParagraph> get paragraphs =>
      _paragraphs ??= license.paragraphs.toList(growable: false);
}

/// The first line or two of [license], without parsing it into paragraphs.
String _summaryOf(LicenseEntry license) {
  final String text;
  if (license is LicenseEntryWithLineBreaks) {
    text = license.text;
  } else {
    // Custom entries have no raw text; this app has none, but fall back safely.
    final paragraphs = license.paragraphs.toList(growable: false);
    text = paragraphs.isEmpty ? '' : paragraphs.first.text;
  }
  final summary = StringBuffer();
  var position = 0;
  while (position < text.length && summary.length < 64) {
    final newline = text.indexOf('\n', position);
    final end = newline < 0 ? text.length : newline;
    final line = text.substring(position, end).trim();
    position = end + 1;
    if (line.isEmpty) {
      if (summary.isNotEmpty) break;
      continue;
    }
    if (summary.isNotEmpty) summary.write(' ');
    summary.write(line);
  }
  final value = summary.toString();
  if (value.isEmpty) return 'View license';
  if (value.length <= 64) return value;
  return '${value.substring(0, 64)}…';
}

/// The licenses view inside the Settings tab: an index with one row per
/// category, or the packages of [group]. The shell owns which one is showing.
class LicensesPage extends StatefulWidget {
  const LicensesPage({
    super.key,
    required this.group,
    required this.onOpenGroup,
    required this.onBack,
    required this.bottomPad,
  });

  final LicenseGroup? group;
  final ValueChanged<LicenseGroup> onOpenGroup;
  final VoidCallback onBack;
  final double bottomPad;

  @override
  State<LicensesPage> createState() => _LicensesPageState();
}

class _LicensesPageState extends State<LicensesPage> {
  /// Licenses never change while the app runs, and reading the registry
  /// re-decodes the NOTICES asset. Load once and reuse across visits.
  static Future<Map<LicenseGroup, List<_Entry>>>? _cache;

  final ScrollController _scroll = ScrollController();
  late final Future<Map<LicenseGroup, List<_Entry>>> _grouped = _cache ??=
      _load();

  static Future<Map<LicenseGroup, List<_Entry>>> _load() async {
    final grouped = <LicenseGroup, List<_Entry>>{
      for (final group in LicenseGroup.values) group: <_Entry>[],
    };
    await for (final license in LicenseRegistry.licenses) {
      final group = _groupFor(license.packages);
      for (final package in license.packages) {
        grouped[group]!.add(_Entry(package, license));
      }
    }
    for (final entries in grouped.values) {
      entries.sort((a, b) => a.package.compareTo(b.package));
    }
    return grouped;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<LicenseGroup, List<_Entry>>>(
      future: _grouped,
      builder: (context, snapshot) {
        final grouped = snapshot.data;
        final group = widget.group;
        if (group != null && grouped != null) {
          return _LicenseGroupPage(
            group: group,
            entries: grouped[group]!,
            onBack: widget.onBack,
            bottomPad: widget.bottomPad,
          );
        }
        return MPage(
          title: 'Licenses',
          scroll: _scroll,
          bottomPad: widget.bottomPad,
          onBack: widget.onBack,
          children: <Widget>[
            Column(
              children: <Widget>[
                const AppIconBadge(size: 56),
                const SizedBox(height: 12),
                Text(
                  'Hyoshi $kAppVersion',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Third-party code bundled with this app',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            if (grouped == null)
              const Center(child: CircularProgressIndicator())
            else
              MSection(
                title: 'Categories',
                rows: <Widget>[
                  for (final group in LicenseGroup.values)
                    if (grouped[group]!.isNotEmpty)
                      MArrowRow(
                        key: ValueKey<String>(group.name),
                        title: _groupLabel(group),
                        summary: grouped[group]!.length == 1
                            ? '1 package'
                            : '${grouped[group]!.length} packages',
                        icon: _groupIcon(group),
                        onTap: () => widget.onOpenGroup(group),
                      ),
                ],
              ),
          ],
        );
      },
    );
  }
}

/// The packages of one category. Tapping one shows its license text.
class _LicenseGroupPage extends StatefulWidget {
  const _LicenseGroupPage({
    required this.group,
    required this.entries,
    required this.onBack,
    required this.bottomPad,
  });

  final LicenseGroup group;
  final List<_Entry> entries;
  final VoidCallback onBack;
  final double bottomPad;

  @override
  State<_LicenseGroupPage> createState() => _LicenseGroupPageState();
}

class _LicenseGroupPageState extends State<_LicenseGroupPage> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _showLicense(BuildContext context, _Entry entry) {
    // The only place a license's paragraphs are parsed: one license, on tap.
    final paragraphs = entry.paragraphs;
    showHyoshiDialog<void>(
      context: context,
      builder: (dialogContext) => HyoshiAlert(
        title: entry.package,
        content: SizedBox(
          height: 320,
          child: SelectionArea(
            child: paragraphs.isEmpty
                ? const Center(child: Text('No license text'))
                : ListView.builder(
                    primary: false,
                    itemCount: paragraphs.length,
                    itemBuilder: (context, index) =>
                        _LicenseParagraphView(paragraphs[index]),
                  ),
          ),
        ),
        actions: <AlertAction>[
          AlertAction(
            'Close',
            () => Navigator.of(dialogContext).pop(),
            primary: true,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    return MPage.sliver(
      title: _groupLabel(widget.group),
      scroll: _scroll,
      bottomPad: widget.bottomPad,
      onBack: widget.onBack,
      // Lazy, so a category with hundreds of engine licenses only builds the
      // rows on screen instead of the whole list in one frame.
      sliver: SliverList.builder(
        itemCount: entries.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) return const _SectionLabel('Packages');
          final entry = entries[index - 1];
          return _PackageRow(
            first: index == 1,
            last: index == entries.length,
            child: MArrowRow(
              key: ValueKey<String>('${entry.package}:${index - 1}'),
              title: entry.package,
              summary: entry.summary,
              icon: _groupIcon(widget.group),
              onTap: () => _showLicense(context, entry),
            ),
          );
        },
      ),
    );
  }
}

/// The label above a group of rows, matching [MSection]'s heading.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

/// One package row styled like a row of [MSection]. Used by the lazy list,
/// where the rows cannot be wrapped in a single animated column.
class _PackageRow extends StatelessWidget {
  const _PackageRow({
    required this.first,
    required this.last,
    required this.child,
  });

  final bool first;
  final bool last;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (HyoshiGlassMode.of(context)) {
      final dark = theme.brightness == Brightness.dark;
      // The panel's own fill, painted per row so it can scroll lazily. Inner
      // corners are square so adjacent rows meet without a seam.
      return DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainer.withValues(alpha: dark ? 0.88 : 0.92),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(first ? 28 : 0),
            bottom: Radius.circular(last ? 28 : 0),
          ),
          border: first
              ? null
              : Border(
                  top: BorderSide(
                    color: scheme.onSurface.withValues(alpha: 0.10),
                  ),
                ),
        ),
        child: child,
      );
    }
    return Padding(
      padding: EdgeInsets.only(top: first ? 0 : 2),
      child: Material(
        color: scheme.surfaceContainer,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(first ? 28 : 6),
            bottom: Radius.circular(last ? 28 : 6),
          ),
        ),
        child: child,
      ),
    );
  }
}

/// One paragraph of a license, indented like Flutter's own license page.
class _LicenseParagraphView extends StatelessWidget {
  const _LicenseParagraphView(this.paragraph);

  final LicenseParagraph paragraph;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    if (paragraph.indent == LicenseParagraph.centeredIndent) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Text(
          paragraph.text,
          style: style?.copyWith(fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
      );
    }
    return Padding(
      padding: EdgeInsetsDirectional.only(
        top: 8,
        start: 16.0 * paragraph.indent,
      ),
      child: Text(paragraph.text, style: style),
    );
  }
}
