import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_controller.dart';
import '../app/app_info.dart';
import '../app/app_settings.dart';
import '../widgets/m_kit.dart';

/// Preset seed colors; the first entry restores the default scheme.
const List<(int, String)> _seedPresets = <(int, String)>[
  (0, 'Default'),
  (0xFF9C27B0, 'Purple'),
  (0xFFE91E63, 'Pink'),
  (0xFFF44336, 'Red'),
  (0xFFFF9800, 'Orange'),
  (0xFF4CAF50, 'Green'),
  (0xFF009688, 'Teal'),
  (0xFF2196F3, 'Blue'),
  (0xFF3F51B5, 'Indigo'),
  (0xFF607D8B, 'Slate'),
];

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.controller,
    required this.settings,
    required this.scroll,
    required this.bottomPad,
  });

  final HyoshiController controller;
  final AppSettings settings;
  final ScrollController scroll;
  final double bottomPad;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  /// Wallpaper colors exist on Android 12+ only.
  bool _dynamicSupported = false;

  @override
  void initState() {
    super.initState();
    DynamicColorPlugin.getCorePalette().then((palette) {
      if (mounted) setState(() => _dynamicSupported = palette != null);
    }).catchError((Object _) {});
  }

  HyoshiController get c => widget.controller;
  AppSettings get s => widget.settings;

  void _showAppInfo() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('App info'),
        content: const SingleChildScrollView(
          child: SelectionArea(
            child: Text(
              'Hyoshi $kAppVersion\n\n'
              'Unofficial fork, AGPL-3.0. Not maintained by YumYummity or '
              'prodeode.\n\n'
              'Chart core: GridlessSekai6 builder (Python).\n\n'
              'github.com/$kRepo',
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final outputDir = s.outputDir;
    return MPage(
      title: 'Settings',
      scroll: widget.scroll,
      bottomPad: widget.bottomPad,
      children: <Widget>[
        MSection(
          title: 'Appearance',
          rows: <Widget>[
            MPad(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.palette_outlined,
                      size: 22,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 16),
                    Text(
                      'Theme',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
                MSegmented(
                  options: const <String>['System', 'Light', 'Dark'],
                  selected: s.themeMode,
                  onSelect: (i) => s.themeMode = i,
                ),
              ],
            ),
            if (_dynamicSupported)
              MSwitchRow(
                key: const ValueKey<String>('dynamic-color'),
                title: 'Dynamic color',
                summary: 'Use colors from your wallpaper',
                icon: Icons.wallpaper,
                value: s.monet,
                onChanged: (v) => s.monet = v,
              ),
            if (!(_dynamicSupported && s.monet))
              _SeedColorRow(
                key: const ValueKey<String>('seed-color'),
                settings: s,
              ),
            MSwitchRow(
              title: 'AMOLED dark',
              summary: 'Pure black background in the dark theme',
              icon: Icons.contrast,
              value: s.amoled,
              onChanged: (v) => s.amoled = v,
            ),
            MDropdownRow(
              title: 'Font',
              icon: Icons.text_fields,
              options: const <String>['Intern', 'Inter', 'System'],
              selected: s.fontChoice,
              onSelect: (i) => s.fontChoice = i,
            ),
            MDropdownRow(
              title: 'Interface style',
              icon: Icons.blur_on,
              options: const <String>['Material', 'Liquid glass'],
              selected: s.uiMode,
              onSelect: (i) => s.uiMode = i,
            ),
            MSwitchRow(
              title: 'Liquid glass tab bar',
              summary: 'Turn off for the plain Material bar (always on in Liquid glass)',
              icon: Icons.grid_view,
              value: s.glassBar,
              onChanged: (v) => s.glassBar = v,
            ),
            MSwitchRow(
              title: 'Haptics',
              summary: 'Vibrate on taps, switches and tab changes',
              icon: Icons.vibration,
              value: s.haptics,
              onChanged: (v) => s.haptics = v,
            ),
          ],
        ),
        MSection(
          title: 'Project',
          rows: <Widget>[
            MSwitchRow(
              title: 'Copy identifier after compiling',
              summary:
                  'Puts the identifier on your clipboard when a compile succeeds',
              icon: Icons.content_copy,
              value: s.autoCopyId,
              onChanged: (v) => s.autoCopyId = v,
            ),
            MArrowRow(
              title: 'Output folder',
              summary:
                  '${HyoshiController.describeOutputFolder(outputDir)}'
                  '${outputDir.trim().isEmpty ? ' (default)' : ''}',
              icon: Icons.folder_outlined,
              onTap: c.pickOutputFolder,
            ),
            if (outputDir.trim().isNotEmpty)
              MArrowRow(
                key: const ValueKey<String>('reset-output'),
                title: 'Reset output folder',
                summary: 'Go back to Downloads/GS6Charts',
                icon: Icons.restart_alt,
                onTap: c.resetOutputFolder,
              ),
            MArrowRow(
              title: 'New project',
              summary: 'Clear every field and start over',
              icon: Icons.add,
              onTap: c.onNewProject,
            ),
          ],
        ),
        MSection(
          title: 'Updates',
          rows: <Widget>[
            MSwitchRow(
              title: 'Check for updates on launch',
              summary: 'Looks up the newest GitHub release each time the app starts',
              icon: Icons.update,
              value: s.updateCheck,
              onChanged: (v) => s.updateCheck = v,
            ),
            MDropdownRow(
              title: 'Update channel',
              icon: Icons.download,
              options: const <String>[
                'Release (stable only)',
                'Preview (includes betas)',
              ],
              selected: s.updateChannel,
              onSelect: (i) => s.updateChannel = i,
            ),
            MArrowRow(
              title: 'Check for updates',
              summary: c.checkingUpdate
                  ? 'Checking…'
                  : 'Current version $kAppVersion',
              icon: Icons.refresh,
              onTap: () {
                if (!c.checkingUpdate) c.checkForUpdate(manual: true);
              },
            ),
          ],
        ),
        MSection(
          title: 'About',
          rows: <Widget>[
            MArrowRow(
              title: 'App info',
              summary: 'Version, license and credits',
              icon: Icons.info_outline,
              onTap: _showAppInfo,
            ),
            MArrowRow(
              title: 'Open-source licenses',
              summary: 'Libraries, fonts and bundled code this app uses',
              icon: Icons.description_outlined,
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'Hyoshi',
                applicationVersion: kAppVersion,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A row of seed swatches (plus a custom hex picker) that regenerates the
/// whole scheme live. Hidden while wallpaper colors drive the scheme.
class _SeedColorRow extends StatelessWidget {
  const _SeedColorRow({super.key, required this.settings});

  final AppSettings settings;

  Future<void> _custom(BuildContext context) async {
    final picked = await showDialog<int>(
      context: context,
      builder: (_) => _CustomSeedDialog(initial: settings.seedColor),
    );
    if (picked != null) settings.seedColor = picked;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tick = HapticsScope.of(context);
    Widget swatch({
      required Color color,
      required VoidCallback onTap,
      required Widget? child,
      String? label,
    }) {
      return Tooltip(
        message: label ?? '',
        child: Material(
          color: color,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              tick();
              onTap();
            },
            child: SizedBox(width: 40, height: 40, child: Center(child: child)),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: <Widget>[
              Icon(Icons.color_lens_outlined, size: 22, color: scheme.primary),
              const SizedBox(width: 16),
              Text('Theme color', style: Theme.of(context).textTheme.bodyLarge),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: Row(
            spacing: 12,
            children: <Widget>[
              for (final (argb, label) in _seedPresets)
                swatch(
                  color: argb == 0
                      ? scheme.surfaceContainerHigh
                      : Color(argb),
                  label: label,
                  onTap: () => settings.seedColor = argb,
                  child: settings.seedColor == argb
                      ? Icon(
                          Icons.check,
                          color: argb == 0 ? scheme.onSurface : Colors.white,
                        )
                      : null,
                ),
              swatch(
                color: scheme.surfaceContainerHigh,
                label: 'Custom color',
                onTap: () => _custom(context),
                child: Icon(Icons.add, color: scheme.onSurface),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CustomSeedDialog extends StatefulWidget {
  const _CustomSeedDialog({required this.initial});

  final int initial;

  @override
  State<_CustomSeedDialog> createState() => _CustomSeedDialogState();
}

class _CustomSeedDialogState extends State<_CustomSeedDialog> {
  late final TextEditingController _text = TextEditingController(
    text: widget.initial == 0
        ? ''
        : widget.initial
            .toRadixString(16)
            .padLeft(8, '0')
            .substring(2)
            .toUpperCase(),
  );

  int? get _parsed {
    final hex = _text.text.trim().replaceFirst('#', '');
    if (hex.length != 6) return null;
    final value = int.tryParse(hex, radix: 16);
    return value == null ? null : 0xFF000000 | value;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parsed = _parsed;
    return AlertDialog(
      title: const Text('Custom color'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: <Widget>[
          TextField(
            controller: _text,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Hex (e.g. 546E7A)',
              border: OutlineInputBorder(),
            ),
          ),
          if (parsed != null)
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color(parsed),
              ),
            ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: parsed == null
              ? null
              : () => Navigator.of(context).pop(parsed),
          child: const Text('Use'),
        ),
      ],
    );
  }
}
