import 'package:material_ui/material_ui.dart';

import '../app/app_controller.dart';
import '../glass/glass.dart';
import '../widgets/form_widgets.dart';

class FilesPage extends StatelessWidget {
  const FilesPage({super.key, required this.controller});

  final HyoshiController controller;

  Future<void> _pick(String key) async {
    final path = await pickFile();
    if (path != null) controller.set(key, path);
  }

  Future<void> _pickChart(int index) async {
    final path = await pickFile();
    if (path != null) controller.setChart(index, 'path', path);
  }

  @override
  Widget build(BuildContext context) {
    final charts = controller.charts;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: <Widget>[
        const SectionTitle('Assets'),
        FileRow(
          label: 'Jacket',
          path: controller.str('jacket'),
          onPick: () => _pick('jacket'),
        ),
        FileRow(
          label: 'Track',
          path: controller.str('track'),
          onPick: () => _pick('track'),
        ),
        FileRow(
          label: 'Preview (max 45 s)',
          path: controller.str('track_pre'),
          onPick: () => _pick('track_pre'),
        ),
        const SectionTitle('Charts'),
        for (var i = 0; i < charts.length; i++)
          HyoshiGlassSurface(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: DropdownButton<String>(
                        value: (charts[i] as Map)['difficulty'] as String? ?? 'normal',
                        isExpanded: true,
                        items: <DropdownMenuItem<String>>[
                          for (final d in difficulties)
                            DropdownMenuItem<String>(value: d, child: Text(d)),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            controller.setChart(i, 'difficulty', value);
                          }
                        },
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: charts.length > 1
                          ? () => controller.removeChart(i)
                          : null,
                    ),
                  ],
                ),
                LabeledField(
                  label: 'Level (1-99)',
                  value: '${(charts[i] as Map)['level'] ?? 1}',
                  keyboardType: TextInputType.number,
                  onChanged: (value) =>
                      controller.setChart(i, 'level', int.tryParse(value) ?? 1),
                ),
                FileRow(
                  label: 'Chart file',
                  path: '${(charts[i] as Map)['path'] ?? ''}',
                  onPick: () => _pickChart(i),
                ),
              ],
            ),
          ),
        OutlinedButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Add difficulty'),
          onPressed: controller.addChart,
        ),
        const SizedBox(height: 20),
        Row(
          children: <Widget>[
            Expanded(
              child: FilledButton(
                onPressed: controller.busy
                    ? null
                    : () => controller.run('build_zip'),
                child: const Text('Build zip'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: controller.busy
                    ? null
                    : () => controller.run('compile_chart'),
                child: const Text('Compile'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
