import 'package:material_ui/material_ui.dart';

import '../app/app_controller.dart';
import '../glass/glass.dart';
import '../widgets/form_widgets.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.controller});

  final HyoshiController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: <Widget>[
        const SectionTitle('Appearance'),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: DropdownButton<int>(
            value: controller.setting<int>('theme_mode', 0),
            isExpanded: true,
            items: const <DropdownMenuItem<int>>[
              DropdownMenuItem<int>(value: 0, child: Text('System')),
              DropdownMenuItem<int>(value: 1, child: Text('Light')),
              DropdownMenuItem<int>(value: 2, child: Text('Dark')),
            ],
            onChanged: (value) {
              if (value != null) controller.setSetting('theme_mode', value);
            },
          ),
        ),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: DropdownButton<int>(
            value: controller.setting<int>('font_choice', 0),
            isExpanded: true,
            items: const <DropdownMenuItem<int>>[
              DropdownMenuItem<int>(value: 0, child: Text('Intern')),
              DropdownMenuItem<int>(value: 1, child: Text('Inter')),
              DropdownMenuItem<int>(value: 2, child: Text('System')),
            ],
            onChanged: (value) {
              if (value != null) controller.setSetting('font_choice', value);
            },
          ),
        ),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SwitchListTile(
            title: const Text('Dynamic color'),
            value: controller.setting<bool>('monet', false),
            onChanged: (value) => controller.setSetting('monet', value),
          ),
        ),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SwitchListTile(
            title: const Text('AMOLED dark'),
            value: controller.setting<bool>('amoled', false),
            onChanged: (value) => controller.setSetting('amoled', value),
          ),
        ),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SwitchListTile(
            title: const Text('Liquid glass bar'),
            value: controller.setting<bool>('glass_bar', true),
            onChanged: (value) => controller.setSetting('glass_bar', value),
          ),
        ),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SwitchListTile(
            title: const Text('Haptics'),
            value: controller.setting<bool>('haptics', true),
            onChanged: (value) => controller.setSetting('haptics', value),
          ),
        ),
        const SectionTitle('Project'),
        LabeledField(
          label: 'Output folder (blank = Downloads/GS6Charts)',
          value: controller.setting<String>('output_dir', ''),
          onChanged: (value) => controller.setSetting('output_dir', value),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.note_add),
          label: const Text('New project'),
          onPressed: controller.loadNewProject,
        ),
        const SectionTitle('Updates'),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SwitchListTile(
            title: const Text('Check on launch'),
            value: controller.setting<bool>('update_check', true),
            onChanged: (value) => controller.setSetting('update_check', value),
          ),
        ),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: DropdownButton<int>(
            value: controller.setting<int>('update_channel', 0),
            isExpanded: true,
            items: const <DropdownMenuItem<int>>[
              DropdownMenuItem<int>(value: 0, child: Text('Release')),
              DropdownMenuItem<int>(value: 1, child: Text('Preview')),
            ],
            onChanged: (value) {
              if (value != null) controller.setSetting('update_channel', value);
            },
          ),
        ),
        const SectionTitle('About'),
        const HyoshiGlassSurface(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Hyoshi'),
              SizedBox(height: 6),
              Text('Unofficial fork - AGPL-3.0'),
              SizedBox(height: 6),
              Text('Chart core: GridlessSekai6 builder (Python)'),
            ],
          ),
        ),
      ],
    );
  }
}
