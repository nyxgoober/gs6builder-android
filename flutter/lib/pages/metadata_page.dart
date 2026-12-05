import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_controller.dart';
import '../glass/glass.dart';
import '../widgets/form_widgets.dart';
import '../widgets/page_scaffold.dart';

class MetadataPage extends StatelessWidget {
  const MetadataPage({super.key, required this.controller});

  final HyoshiController controller;

  Future<void> _pickMv(int index) async {
    final path = await pickFile();
    if (path != null) controller.setMv(index, 'path', path);
  }

  Future<void> _pickAlt(String key, int index) async {
    final path = await pickFile();
    if (path != null) controller.setAltVocal(index, key, path);
  }

  @override
  Widget build(BuildContext context) {
    return HyoshiPage(
      title: 'Metadata',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: <Widget>[
        const SectionTitle('Song'),
        for (final key in <String>['title', 'artist', 'charter'])
          LabeledField(
            label: key,
            value: controller.str(key),
            onChanged: (value) => controller.set(key, value),
          ),
        for (final key in <String>[
          'lyricist',
          'composer',
          'arranger',
          'vocals',
          'collab',
          'original',
        ])
          LabeledField(
            label: key,
            value: controller.str(key),
            onChanged: (value) => controller.set(key, value),
          ),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SwitchListTile(
            title: const Text('Full-length song'),
            value: controller.flag('is_full'),
            onChanged: (value) => controller.set('is_full', value),
          ),
        ),
        const SectionTitle('Offsets'),
        LabeledField(
          label: 'Chart offset (ms)',
          value: '${controller.number('offset_ms')}',
          keyboardType: TextInputType.number,
          onChanged: (value) => controller.setNumberText('offset_ms', value),
        ),
        LabeledField(
          label: 'Music video offset (ms)',
          value: '${controller.number('mv_offset_ms')}',
          keyboardType: TextInputType.number,
          onChanged: (value) => controller.setNumberText('mv_offset_ms', value),
        ),
        const SectionTitle('Identifier'),
        LabeledField(
          label: 'Chart identifier',
          value: controller.str('identifier'),
          onChanged: (value) => controller.set('identifier', value),
        ),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                onPressed: controller.regenerateIdentifier,
                child: const Text('Regenerate'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  final id = controller.str('identifier');
                  if (id.isNotEmpty) {
                    Clipboard.setData(ClipboardData(text: id));
                  }
                },
                child: const Text('Copy'),
              ),
            ),
          ],
        ),
        const SectionTitle('Music videos'),
        for (var i = 0; i < controller.mvs.length; i++)
          HyoshiGlassSurface(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 10),
            child: Column(
              children: <Widget>[
                DropdownButton<String>(
                  value: (controller.mvs[i] as Map)['kind'] as String? ?? 'ogmv',
                  isExpanded: true,
                  items: const <DropdownMenuItem<String>>[
                    DropdownMenuItem<String>(value: 'ogmv', child: Text('ogmv')),
                    DropdownMenuItem<String>(value: '2dmv', child: Text('2dmv')),
                  ],
                  onChanged: (value) {
                    if (value != null) controller.setMv(i, 'kind', value);
                  },
                ),
                FileRow(
                  label: 'Video',
                  path: '${(controller.mvs[i] as Map)['path'] ?? ''}',
                  onPick: () => _pickMv(i),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => controller.removeMv(i),
                    child: const Text('Remove'),
                  ),
                ),
              ],
            ),
          ),
        OutlinedButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Add music video'),
          onPressed: controller.addMv,
        ),
        const SectionTitle('Alternate vocals'),
        for (var i = 0; i < controller.altVocals.length; i++)
          HyoshiGlassSurface(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 10),
            child: Column(
              children: <Widget>[
                LabeledField(
                  label: 'Name',
                  value: '${(controller.altVocals[i] as Map)['name'] ?? ''}',
                  onChanged: (value) => controller.setAltVocal(i, 'name', value),
                ),
                FileRow(
                  label: 'Audio',
                  path: '${(controller.altVocals[i] as Map)['audio'] ?? ''}',
                  onPick: () => _pickAlt('audio', i),
                ),
                FileRow(
                  label: 'Preview',
                  path: '${(controller.altVocals[i] as Map)['preview'] ?? ''}',
                  onPick: () => _pickAlt('preview', i),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => controller.removeAltVocal(i),
                    child: const Text('Remove'),
                  ),
                ),
              ],
            ),
          ),
        OutlinedButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Add alternate vocal'),
          onPressed: controller.addAltVocal,
        ),
      ],
    ));
  }
}
