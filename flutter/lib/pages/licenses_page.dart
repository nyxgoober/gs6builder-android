import 'package:flutter/foundation.dart'
    show LicenseEntry, LicenseRegistry;
import 'package:material_ui/material_ui.dart';

import '../app/app_info.dart';
import '../app/popups.dart';
import '../glass/glass.dart';
import '../widgets/m_kit.dart';

/// The groups shown on the licenses page, in display order.
enum LicenseGroup { backend, frontend, utilities, libraries, other }

String _groupLabel(LicenseGroup group) => switch (group) {
  LicenseGroup.backend => 'Backend',
  LicenseGroup.frontend => 'Frontend',
  LicenseGroup.utilities => 'Utilities',
  LicenseGroup.libraries => 'Libraries',
  LicenseGroup.other => 'Other',
};

IconData _groupIcon(LicenseGroup group) => switch (group) {
  LicenseGroup.backend => Icons.terminal,
  LicenseGroup.frontend => Icons.layers_outlined,
  LicenseGroup.utilities => Icons.build_outlined,
  LicenseGroup.libraries => Icons.account_tree_outlined,
  LicenseGroup.other => Icons.more_horiz,
};

/// Known packages are placed in the group that describes what they do here;
/// the rest are matched by name and then fall back to Other.
const Map<String, LicenseGroup> _known = <String, LicenseGroup>{
  'flutter': LicenseGroup.frontend,
  'sky_engine': LicenseGroup.frontend,
  'material_ui': LicenseGroup.frontend,
  'liquid_glass_widgets': LicenseGroup.frontend,
  'dynamic_color': LicenseGroup.frontend,
  'cupertino_ui': LicenseGroup.frontend,
  'shared_preferences': LicenseGroup.backend,
  'shared_preferences_android': LicenseGroup.backend,
  'shared_preferences_platform_interface': LicenseGroup.backend,
  'path_provider': LicenseGroup.backend,
  'path_provider_android': LicenseGroup.backend,
  'path_provider_platform_interface': LicenseGroup.backend,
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
  'Mornye (liquid glass components)': LicenseGroup.libraries,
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
        name.contains('permission')) {
      return LicenseGroup.utilities;
    }
    if (name.contains('storage') ||
        name.contains('preference') ||
        name.contains('provider') ||
        name.contains('sqlite')) {
      return LicenseGroup.backend;
    }
    if (name.contains('ui') || name.contains('flutter')) {
      return LicenseGroup.frontend;
    }
  }
  return LicenseGroup.other;
}

class _Entry {
  const _Entry(this.package, this.license);

  final String package;
  final LicenseEntry license;
}

/// A licenses page grouped by what each dependency does in Hyoshi.
class LicensesPage extends StatefulWidget {
  const LicensesPage({super.key});

  @override
  State<LicensesPage> createState() => _LicensesPageState();
}

class _LicensesPageState extends State<LicensesPage> {
  late final Future<List<LicenseEntry>> _licenses = LicenseRegistry.licenses
      .fold<List<LicenseEntry>>(
        <LicenseEntry>[],
        (entries, license) => entries..add(license),
      );

  void _showLicense(BuildContext context, _Entry entry) {
    final text = entry.license.paragraphs
        .map((p) => '${'  ' * p.indent}${p.text.trimRight()}')
        .join('\n\n');
    showHyoshiDialog<void>(
      context: context,
      builder: (dialogContext) => HyoshiAlert(
        title: entry.package,
        content: SizedBox(
          height: 320,
          child: SelectionArea(
            child: SingleChildScrollView(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodySmall,
              ),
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

  String _summary(LicenseEntry license) {
    if (license.paragraphs.isEmpty) return 'View license';
    final first = license.paragraphs.first.text.trim();
    if (first.length <= 64) return first;
    return '${first.substring(0, 64)}…';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Open-source licenses')),
      body: FutureBuilder<List<LicenseEntry>>(
        future: _licenses,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final grouped = <LicenseGroup, List<_Entry>>{
            for (final group in LicenseGroup.values) group: <_Entry>[],
          };
          for (final license in snapshot.data ?? const <LicenseEntry>[]) {
            final group = _groupFor(license.packages);
            for (final package in license.packages) {
              grouped[group]!.add(_Entry(package, license));
            }
          }
          for (final entries in grouped.values) {
            entries.sort((a, b) => a.package.compareTo(b.package));
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                child: Column(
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
              ),
              for (final group in LicenseGroup.values)
                if (grouped[group]!.isNotEmpty)
                  MSection(
                    title: _groupLabel(group),
                    rows: <Widget>[
                      for (final entry in grouped[group]!)
                        MArrowRow(
                          key: ValueKey<String>('${group.name}:${entry.package}'),
                          title: entry.package,
                          summary: _summary(entry.license),
                          icon: _groupIcon(group),
                          onTap: () => _showLicense(context, entry),
                        ),
                    ],
                  ),
            ],
          );
        },
      ),
    );
  }
}
