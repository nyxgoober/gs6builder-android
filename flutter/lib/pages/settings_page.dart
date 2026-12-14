import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_controller.dart';
import '../app/app_info.dart';
import '../app/app_settings.dart';
import '../app/popups.dart';
import '../app/shell_parts.dart';
import '../bridge/bridge_client.dart' show BackendKind, backendKindForPlatform;
import '../glass/glass.dart';
import '../widgets/confetti_tap.dart';
import '../widgets/m_kit.dart';

/// Preset seed colors; the first entry restores the default scheme.
const List<(int, String)> _seedPresets = <(int, String)>[
  (0, 'Default'),
  (-1, 'Neutral'),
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
    required this.onOpenLicenses,
  });

  final HyoshiController controller;
  final AppSettings settings;
  final ScrollController scroll;
  final double bottomPad;
  final VoidCallback onOpenLicenses;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  /// Wallpaper colors exist on Android 12+ only.
  bool _dynamicSupported = false;

  @override
  void initState() {
    super.initState();
    DynamicColorPlugin.getCorePalette()
        .then((palette) {
          if (mounted) setState(() => _dynamicSupported = palette != null);
        })
        .catchError((Object _) {});
  }

  HyoshiController get c => widget.controller;
  AppSettings get s => widget.settings;

  void _showAppInfo() {
    showHyoshiDialog<void>(
      context: context,
      builder: (dialogContext) => HyoshiAlert(
        title: 'App info',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: <Widget>[
            ConfettiTap(onBurst: c.tick, child: const AppIconBadge(size: 64)),
            Text(
              'Hyoshi $kAppVersion',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              'Unofficial GridlessSekai6 chart builder.\n'
              'AGPL-3.0 · github.com/$kRepo',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: <AlertAction>[
          AlertAction(
            'OK',
            () => Navigator.of(dialogContext).pop(),
            primary: true,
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
            MDropdownRow(
              key: const ValueKey<String>('interface-style'),
              title: 'Interface style',
              icon: Icons.blur_on,
              options: const <String>['Material', 'Liquid glass'],
              selected: s.uiMode,
              onSelect: (i) => s.uiMode = i,
            ),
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
                    Text('Theme', style: Theme.of(context).textTheme.bodyLarge),
                    const SizedBox(width: 16),
                    Expanded(
                      child: HyoshiGlassMode.of(context)
                          ? MSoftSelector(
                              labels: const <String>['System', 'Light', 'Dark'],
                              selected: s.themeMode,
                              onSelect: (i) => s.themeMode = i,
                            )
                          : MSegmented(
                              options: const <String>[
                                'System',
                                'Light',
                                'Dark',
                              ],
                              selected: s.themeMode,
                              onSelect: (i) => s.themeMode = i,
                            ),
                    ),
                  ],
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
                onChanged: (v) {
                  s.monet = v;
                  // Wallpaper colours replace the scheme, so Neutral must not
                  // linger and take over again when Dynamic color is off.
                  if (v && s.neutral) s.seedColor = 0;
                },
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
              key: const ValueKey<String>('background'),
              title: 'Background',
              icon: Icons.gradient,
              options: const <String>['Default', 'Gradient'],
              selected: s.bgGradient ? 1 : 0,
              onSelect: (i) => s.bgGradient = i == 1,
            ),
            if (s.bgGradient)
              _GradientRow(
                key: const ValueKey<String>('gradient'),
                settings: s,
              ),
            MDropdownRow(
              title: 'Font',
              icon: Icons.text_fields,
              options: const <String>['Intern', 'Inter', 'System'],
              selected: s.fontChoice,
              onSelect: (i) => s.fontChoice = i,
            ),
            // The sidebar layout has no tab bar.
            if (!s.liquid &&
                MediaQuery.sizeOf(context).width < kDesktopUiBreakpoint)
              MSwitchRow(
                key: const ValueKey<String>('glass-bar'),
                title: 'Liquid glass tab bar',
                summary: 'Turn off for the plain Material bar',
                icon: Icons.grid_view,
                value: s.glassBar,
                onChanged: (v) => s.glassBar = v,
              ),
            // Computers have nothing to vibrate. This follows the backend, so
            // a wide Android tablet keeps the switch.
            if (backendKindForPlatform() != BackendKind.desktop)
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
              summary: 'Puts the identifier on your clipboard when a compile succeeds',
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
              summary:
                  'Looks up the newest GitHub release each time the app starts',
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
              onTap: widget.onOpenLicenses,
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
    final picked = await showHyoshiDialog<int>(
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
                  color: argb == -1
                      ? const Color(0xFF9E9E9E)
                      : argb == 0
                      ? scheme.surfaceContainerHigh
                      : Color(argb),
                  label: label,
                  onTap: () => settings.seedColor = argb,
                  child: settings.seedColor == argb
                      ? Icon(
                          Icons.check,
                          color: argb <= 0 ? scheme.onSurface : Colors.white,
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
    return HyoshiAlert(
      title: 'Custom color',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: <Widget>[
          HyoshiTextField(
            controller: _text,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            label: 'Hex (e.g. 546E7A)',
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
      actions: <AlertAction>[
        AlertAction('Cancel', () => Navigator.of(context).pop()),
        AlertAction(
          'Use',
          parsed == null ? null : () => Navigator.of(context).pop(parsed),
          primary: true,
        ),
      ],
    );
  }
}

const List<String> _gradientPresets = <String>[
  '7F7FD5,86A8E7,91EAE4',
  'FF9A8B,FF6A88,FF99AC',
  '437055,3E6E74',
  'F6D365,FDA085',
  '0F2027,203A43,2C5364',
  '8E2DE2,4A00E0',
];

/// Gradient presets, a custom colour list, direction and strength.
class _GradientRow extends StatefulWidget {
  const _GradientRow({super.key, required this.settings});

  final AppSettings settings;

  @override
  State<_GradientRow> createState() => _GradientRowState();
}

class _GradientRowState extends State<_GradientRow> {
  /// The slider position during a drag. Saved on release, because saving
  /// rebuilds the whole app.
  double? _dragging;

  AppSettings get s => widget.settings;

  Future<void> _custom() async {
    final picked = await showHyoshiDialog<String>(
      context: context,
      builder: (_) => _GradientDialog(initial: s.bgColors),
    );
    if (picked != null) s.bgColors = picked;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tick = HapticsScope.of(context);
    Widget swatch({
      required String label,
      required VoidCallback onTap,
      required Widget? child,
      List<Color>? colors,
    }) {
      return Tooltip(
        message: label,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            tick();
            onTap();
          },
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors == null ? scheme.surfaceContainerHigh : null,
              gradient: colors == null
                  ? null
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: colors,
                    ),
            ),
            child: child,
          ),
        ),
      );
    }

    final strength = _dragging ?? s.bgStrength.clamp(30, 100).toDouble();
    return MPad(
      children: <Widget>[
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: 12,
            children: <Widget>[
              for (var i = 0; i < _gradientPresets.length; i++)
                swatch(
                  label: 'Gradient ${i + 1}',
                  colors: AppSettings.parseColors(_gradientPresets[i]),
                  onTap: () => s.bgColors = _gradientPresets[i],
                  child: s.bgColors == _gradientPresets[i]
                      ? const Icon(Icons.check, color: Colors.white)
                      : null,
                ),
              swatch(
                label: 'Custom gradient',
                onTap: _custom,
                child: Icon(Icons.add, color: scheme.onSurface),
              ),
            ],
          ),
        ),
        const MHint('Direction'),
        HyoshiGlassMode.of(context)
            ? MSoftSelector(
                labels: const <String>[
                  'Down',
                  'Down right',
                  'Right',
                  'Up right',
                ],
                icons: const <IconData>[
                  Icons.arrow_downward,
                  Icons.south_east,
                  Icons.arrow_forward,
                  Icons.north_east,
                ],
                selected: s.bgDirection.clamp(0, 3),
                onSelect: (i) => s.bgDirection = i,
              )
            : MIconSegmented(
                icons: const <IconData>[
                  Icons.arrow_downward,
                  Icons.south_east,
                  Icons.arrow_forward,
                  Icons.north_east,
                ],
                tooltips: const <String>[
                  'Down',
                  'Down right',
                  'Right',
                  'Up right',
                ],
                selected: s.bgDirection.clamp(0, 3),
                onSelect: (i) => s.bgDirection = i,
              ),
        MHint('Strength ${strength.round()}%'),
        MSlider(
          min: 30,
          max: 100,
          divisions: 14,
          value: strength,
          onChanged: (v) => setState(() => _dragging = v),
          onChangeEnd: (v) {
            s.bgStrength = v.round();
            setState(() => _dragging = null);
          },
        ),
      ],
    );
  }
}

class _GradientDialog extends StatefulWidget {
  const _GradientDialog({required this.initial});

  final String initial;

  @override
  State<_GradientDialog> createState() => _GradientDialogState();
}

class _GradientDialogState extends State<_GradientDialog> {
  late final TextEditingController _text = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppSettings.parseColors(_text.text);
    return HyoshiAlert(
      title: 'Custom gradient',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: <Widget>[
          HyoshiTextField(
            controller: _text,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            label: '2 to 4 hex colors',
            helper: 'Example: 1A2980, 26D0CE',
          ),
          if (colors != null)
            Container(
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(colors: colors),
              ),
            ),
        ],
      ),
      actions: <AlertAction>[
        AlertAction('Cancel', () => Navigator.of(context).pop()),
        AlertAction(
          'Use',
          colors == null
              ? null
              : () => Navigator.of(context).pop(_text.text.trim()),
          primary: true,
        ),
      ],
    );
  }
}
