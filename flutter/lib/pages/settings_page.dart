import 'package:material_ui/material_ui.dart';

import '../app/app_controller.dart';
import '../glass/glass.dart';
import '../widgets/form_widgets.dart';
import '../widgets/page_scaffold.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.controller});

  final HyoshiController controller;

  static const List<Color> _seeds = <Color>[
    Color(0xFF5B8DEF),
    Color(0xFFE91E63),
    Color(0xFF009688),
    Color(0xFFFF9800),
    Color(0xFF9C27B0),
  ];

  void _info(BuildContext context, String title, String body) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return HyoshiPage(
      title: 'Settings',
      child: ListView(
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
              if (value != null) {
                controller.tick();
                controller.setSetting('theme_mode', value);
              }
            },
          ),
        ),
        const SectionTitle('Theme color'),
        HyoshiGlassSurface(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 12,
            children: <Widget>[
              for (final color in _seeds)
                InkWell(
                  onTap: () {
                    controller.tick();
                    controller.setSetting('seed_color', color.toARGB32());
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: controller.setting<int>('seed_color', 0) ==
                                color.toARGB32()
                            ? Colors.white
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                ),
            ],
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
              if (value != null) {
                controller.tick();
                controller.setSetting('font_choice', value);
              }
            },
          ),
        ),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SwitchListTile(
            title: const Text('Dynamic color'),
            subtitle: const Text('Wallpaper colors on Android 12+, accent on desktop'),
            value: controller.setting<bool>('monet', false),
            onChanged: (value) {
              controller.tick();
              controller.setSetting('monet', value);
            },
          ),
        ),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SwitchListTile(
            title: const Text('AMOLED dark'),
            value: controller.setting<bool>('amoled', false),
            onChanged: (value) {
              controller.tick();
              controller.setSetting('amoled', value);
            },
          ),
        ),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SwitchListTile(
            title: const Text('Liquid glass bar'),
            value: controller.setting<bool>('glass_bar', true),
            onChanged: (value) {
              controller.tick();
              controller.setSetting('glass_bar', value);
            },
          ),
        ),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SwitchListTile(
            title: const Text('Haptics'),
            value: controller.setting<bool>('haptics', true),
            onChanged: (value) {
              controller.tick();
              controller.setSetting('haptics', value);
            },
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
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SwitchListTile(
            title: const Text('Copy identifier after compiling'),
            value: controller.setting<bool>('auto_copy_id', true),
            onChanged: (value) {
              controller.tick();
              controller.setSetting('auto_copy_id', value);
            },
          ),
        ),
        const SectionTitle('Updates'),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SwitchListTile(
            title: const Text('Check on launch'),
            value: controller.setting<bool>('update_check', true),
            onChanged: (value) {
              controller.tick();
              controller.setSetting('update_check', value);
            },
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
              if (value != null) {
                controller.tick();
                controller.setSetting('update_channel', value);
              }
            },
          ),
        ),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: ListTile(
            title: const Text('Check for updates'),
            subtitle: const Text('Development build - updates disabled'),
            onTap: () => _info(
              context,
              'Updates',
              'This development build does not check for updates yet.',
            ),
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
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: ListTile(
            title: const Text('Open-source licenses'),
            onTap: () => _info(
              context,
              'Licenses',
              'AGPL-3.0 (Hyoshi), MIT (liquid_glass_widgets, file_picker), '
              'and the upstream GridlessSekai6 builder.',
            ),
          ),
        ),
        HyoshiGlassSurface(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: ListTile(
            title: const Text('App info'),
            onTap: () => _info(
              context,
              'App info',
              'Development build. Python core is currently stubbed; the UI '
              'is usable but no charts are produced yet.',
            ),
          ),
        ),
      ],
    ));
  }
}
