import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../widgets/m_kit.dart';
import 'app_controller.dart';

/// The Import popup: pick a source, paste a link or choose a zip.
class ImportSheet extends StatefulWidget {
  const ImportSheet({super.key, required this.controller});

  final HyoshiController controller;

  @override
  State<ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends State<ImportSheet> {
  HyoshiController get c => widget.controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isZip = c.importKind == 2;
    final canImport =
        c.ready && !c.busy && (isZip || c.importUrl.trim().isNotEmpty);
    return AnimatedPadding(
      duration: const Duration(milliseconds: 100),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: <Widget>[
            Text(
              'Import',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            _SheetCard(
              child: MDropdownRow(
                title: 'Source',
                options: kImportKinds,
                selected: c.importKind,
                onSelect: (i) => setState(() => c.importKind = i),
              ),
            ),
            if (isZip)
              const MHint(
                'Pick a project .zip exported by this app or the desktop builder.',
              )
            else
              MTextField(
                value: c.importUrl,
                label: 'Level link',
                onChanged: (v) => setState(() => c.importUrl = v),
              ),
            MButton(
              primary: true,
              onPressed: canImport
                  ? () => c.requestImport(
                      closeSheet: () => Navigator.of(context).pop(),
                    )
                  : null,
              child: Text(isZip ? 'Choose .zip…' : 'Import'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens when Compile is pressed and everything required is filled in.
/// Pops with whether to also build the project zip.
class CompileSheet extends StatefulWidget {
  const CompileSheet({super.key});

  @override
  State<CompileSheet> createState() => _CompileSheetState();
}

class _CompileSheetState extends State<CompileSheet> {
  bool _alsoZip = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: <Widget>[
          Text(
            'Compile',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          _SheetCard(
            child: MSwitchRow(
              title: 'Also build project ZIP',
              value: _alsoZip,
              onChanged: (v) => setState(() => _alsoZip = v),
            ),
          ),
          MButton(
            primary: true,
            onPressed: () => Navigator.of(context).pop(_alsoZip),
            child: const Text('Compile'),
          ),
        ],
      ),
    );
  }
}

class _SheetCard extends StatelessWidget {
  const _SheetCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: HyoshiGlassMode.of(context)
          ? scheme.onSurface.withValues(alpha: 0.08)
          : scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
