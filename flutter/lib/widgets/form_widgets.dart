import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';

const List<String> difficulties = <String>[
  'easy',
  'normal',
  'hard',
  'expert',
  'master',
  'append',
];

const List<String> vocalTypes = <String>[
  'sekai',
  'original_song',
  'another_vocal',
];

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}

class LabeledField extends StatefulWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.maxLines = 1,
    this.keyboardType,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final int maxLines;
  final TextInputType? keyboardType;

  @override
  State<LabeledField> createState() => _LabeledFieldState();
}

class _LabeledFieldState extends State<LabeledField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(LabeledField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) _controller.text = widget.value;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HyoshiGlassSurface(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: TextField(
        controller: _controller,
        maxLines: widget.maxLines,
        keyboardType: widget.keyboardType,
        decoration: InputDecoration(
          labelText: widget.label,
          border: InputBorder.none,
        ),
        onChanged: widget.onChanged,
      ),
    );
  }
}

class FileRow extends StatelessWidget {
  const FileRow({
    super.key,
    required this.label,
    required this.path,
    required this.onPick,
  });

  final String label;
  final String path;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final name = path.isEmpty ? 'Not selected' : Uri.parse(path).pathSegments.last;
    return HyoshiGlassSurface(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: ListTile(
        title: Text(label),
        subtitle: Text(name, overflow: TextOverflow.ellipsis),
        trailing: IconButton(
          icon: const Icon(Icons.folder_open),
          onPressed: onPick,
        ),
      ),
    );
  }
}

Future<String?> pickFile({FileType type = FileType.any}) async {
  // file_picker v13: static pickFile() returns a single PlatformFile? and
  // an empty/null result means the user cancelled.
  final file = await FilePicker.pickFile(type: type);
  return file?.path;
}
