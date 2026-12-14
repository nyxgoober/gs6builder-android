import 'package:material_ui/material_ui.dart';

import '../app/app_controller.dart';
import '../widgets/m_kit.dart';

/// Converts a single chart between formats; does not touch the project.
class ConvertPage extends StatelessWidget {
  const ConvertPage({
    super.key,
    required this.controller,
    required this.scroll,
    required this.bottomPad,
  });

  final HyoshiController controller;
  final ScrollController scroll;
  final double bottomPad;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return MPage(
      title: 'Convert',
      scroll: scroll,
      bottomPad: bottomPad,
      children: <Widget>[
        MSection(
          title: 'Chart converter',
          rows: <Widget>[
            MPad(
              children: <Widget>[
                const MHint(
                  'Features the output format cannot hold are lost, so keep '
                  'your original file.',
                ),
                MFileRow(
                  label: 'Chart file',
                  path: c.convertPath,
                  onPick: c.pickConvertChart,
                ),
              ],
            ),
            MDropdownRow(
              title: 'Output format',
              options: kExportLabels,
              selected: c.convertFormat,
              onSelect: c.setConvertFormat,
            ),
            MPad(
              children: <Widget>[
                MButton(
                  primary: true,
                  onPressed: c.ready && !c.busy && c.convertPath.isNotEmpty
                      ? c.convertChart
                      : null,
                  child: const Text('Convert'),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
