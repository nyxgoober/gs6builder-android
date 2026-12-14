import 'package:material_ui/material_ui.dart';

import '../app/app_controller.dart';
import '../glass/glass.dart';
import '../widgets/form_widgets.dart';
import '../widgets/page_scaffold.dart';

/// Import entry point. The Python side owns the actual level download and zip
/// parsing; this page only collects the input and hands it to the bridge.
class ImportPage extends StatefulWidget {
  const ImportPage({super.key, required this.controller});

  final HyoshiController controller;

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  final TextEditingController _link = TextEditingController();
  String _site = 'untitledcharts';

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  Future<void> _importZip() async {
    final path = await pickFile();
    if (path != null) {
      await widget.controller.bridge.call('import_zip', <Object?>[path]);
      await widget.controller.loadNewProject();
    }
  }

  Future<void> _importLink() async {
    final link = _link.text.trim();
    if (link.isEmpty) return;
    await widget.controller.bridge.call(
      'import_level',
      <Object?>[_site, link],
    );
    await widget.controller.loadNewProject();
  }

  @override
  Widget build(BuildContext context) {
    return HyoshiPage(
      title: 'Import',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: <Widget>[
        const SectionTitle('Project zip'),
        const HyoshiGlassSurface(
          padding: EdgeInsets.all(16),
          child: Text('Restore a project .zip exported by the builder.'),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          icon: const Icon(Icons.upload_file),
          label: const Text('Choose .zip'),
          onPressed: widget.controller.busy ? null : _importZip,
        ),
        const SectionTitle('Level link'),
        LabeledField(
          label: 'UntitledCharts / CC Archive URL',
          value: _link.text,
          onChanged: (value) => _link.text = value,
        ),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: DropdownButton<String>(
            value: _site,
            isExpanded: true,
            items: const <DropdownMenuItem<String>>[
              DropdownMenuItem<String>(
                value: 'untitledcharts',
                child: Text('UntitledCharts'),
              ),
              DropdownMenuItem<String>(
                value: 'ccarchive',
                child: Text('CC Archive'),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _site = value);
            },
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          icon: const Icon(Icons.link),
          label: const Text('Import level'),
          onPressed: widget.controller.busy ? null : _importLink,
        ),
      ],
    ));
  }
}
