import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../widgets/m_kit.dart';
import 'app_controller.dart';

/// Height of the Build zip / Compile row that floats above the mobile tab bar.
const double kActionRowHeight = 64;

/// Window width at which the UI switches from the bottom bar to the sidebar.
///
/// UI only. A tablet with a wide window gets the desktop layout but keeps the
/// mobile backend — never use this value to choose a backend or transport.
const double kDesktopUiBreakpoint = 1000;

/// Width of the always-expanded desktop sidebar.
const double kSidebarWidth = 240;

/// Icons for [kTabLabels], in the same order.
const List<IconData> kTabIcons = <IconData>[
  Icons.file_download_outlined,
  Icons.folder_outlined,
  Icons.edit_outlined,
  Icons.swap_horiz_outlined,
  Icons.settings_outlined,
];

/// Build zip + Compile. Compile turns primary once everything required is in.
class ShellActionRow extends StatelessWidget {
  const ShellActionRow({
    super.key,
    required this.controller,
    required this.solid,
    this.compact = false,
  });

  final HyoshiController controller;

  /// True in the plain mobile layout, where the row sits on a solid background.
  final bool solid;

  /// On desktop the buttons sit at the bottom right instead of spanning the
  /// full width above the tab bar.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final bg = Theme.of(context).colorScheme.surface;
    final canCompile = c.ready && c.missingFields().isEmpty;
    final buttons = <Widget>[
      MButton(
        floating: true,
        onPressed: c.ready && !c.busy ? c.buildZip : null,
        child: const Text('Build zip'),
      ),
      MButton(
        floating: true,
        primary: canCompile,
        onPressed: c.busy ? null : c.onCompilePressed,
        child: const Text('Compile'),
      ),
    ];
    final row = SizedBox(
      height: kActionRowHeight,
      child: Padding(
        padding: compact
            ? EdgeInsets.zero
            : const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(
          mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
          spacing: 8,
          children: <Widget>[
            for (final button in buttons)
              if (compact)
                SizedBox(width: 150, height: 48, child: button)
              else
                Expanded(child: SizedBox.expand(child: button)),
          ],
        ),
      ),
    );
    return solid ? ColoredBox(color: bg, child: row) : row;
  }
}

class ShellToast extends StatelessWidget {
  const ShellToast({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.inverseSurface,
      shape: const StadiumBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Text(text, style: TextStyle(color: scheme.onInverseSurface)),
      ),
    );
  }
}

/// While Python works, lock the whole app behind a progress dialog.
class ShellBusyOverlay extends StatelessWidget {
  const ShellBusyOverlay({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        const ModalBarrier(color: Color(0x66000000), dismissible: false),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _BusyCard(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: <Widget>[
                      Text(
                        'Working…',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const LinearProgressIndicator(),
                      Text(status, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BusyCard extends StatelessWidget {
  const _BusyCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (HyoshiGlassMode.of(context)) {
      return HyoshiGlassPanel(radius: 32, child: child);
    }
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: child,
    );
  }
}
