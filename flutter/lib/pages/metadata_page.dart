import 'package:material_ui/material_ui.dart';

import '../app/app_controller.dart';
import '../widgets/m_kit.dart';

class MetadataPage extends StatelessWidget {
  const MetadataPage({
    super.key,
    required this.controller,
    required this.scroll,
    required this.bottomPad,
  });

  final HyoshiController controller;
  final ScrollController scroll;
  final double bottomPad;

  Widget _field(
    String label,
    String key, {
    String? hint,
    bool number = false,
  }) {
    return MTextField(
      value: controller.str(key),
      label: label,
      hint: hint,
      number: number,
      onChanged: (v) => controller.set(key, v),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return MPage(
      title: 'Metadata',
      scroll: scroll,
      bottomPad: bottomPad,
      children: <Widget>[
        MSection(
          title: 'Credits',
          rows: <Widget>[
            MPad(
              children: <Widget>[
                _field('Title*', 'title'),
                _field('Charter*', 'charter'),
                _field('Lyricist*', 'lyricist'),
                _field('Composer*', 'composer'),
                _field('Arranger*', 'arranger'),
                _field('Artist*', 'artist'),
                _field('Vocals*', 'vocals'),
              ],
            ),
            MSwitchRow(
              title: 'Full-length',
              summary: 'Not a game-size cut',
              value: c.flag('is_full'),
              onChanged: (v) => c.set('is_full', v),
            ),
          ],
        ),
        MSection(
          title: 'Timing & links',
          rows: <Widget>[
            MPad(
              children: <Widget>[
                _field(
                  'offset_ms',
                  'offset_ms',
                  hint: 'Global chart timing offset (applies to all difficulties)',
                  number: true,
                ),
                _field(
                  'additional_mv_offset_ms',
                  'mv_offset_ms',
                  hint: 'Global extra MV offset',
                  number: true,
                ),
                _field('original (URL)', 'original', hint: 'Optional'),
                _field('Collab (optional)', 'collab'),
              ],
            ),
          ],
        ),
        MSection(
          title: 'Identity',
          rows: <Widget>[
            MPad(
              children: <Widget>[
                const MHint(
                  'This identifier uniquely names the chart. Re-exporting with '
                  'the same identifier updates that chart in the game instead '
                  'of adding a duplicate. Keep it after your first export. You '
                  "may paste your own: two valid v4 UUIDs joined by '_'.",
                ),
                MTextField(
                  value: c.str('identifier'),
                  onChanged: (v) => c.set('identifier', v),
                ),
                Row(
                  spacing: 8,
                  children: <Widget>[
                    Expanded(
                      child: MButton(
                        onPressed: c.regenerateIdentifier,
                        child: const Text('Regenerate'),
                      ),
                    ),
                    Expanded(
                      child: MButton(
                        onPressed: c.copyIdentifier,
                        child: const Text('Copy'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
