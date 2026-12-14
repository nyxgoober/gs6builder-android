import 'package:file_picker/file_picker.dart' show FileType;
import 'package:material_ui/material_ui.dart';

import '../app/app_controller.dart';
import '../widgets/m_kit.dart';

class FilesPage extends StatelessWidget {
  const FilesPage({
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
      title: 'Files',
      scroll: scroll,
      bottomPad: bottomPad,
      children: <Widget>[
        MSection(
          title: 'Song files',
          rows: <Widget>[
            MPad(
              children: <Widget>[
                // One child, so a folded preview adds no gap to the pane.
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    MFileRow(
                      label: 'Jacket (image)*',
                      path: c.str('jacket'),
                      onPick: () =>
                          c.pick(FileType.image, (p) => c.set('jacket', p)),
                    ),
                    MImagePreview(path: c.str('jacket')),
                  ],
                ),
                MFileRow(
                  label: 'Audio track*',
                  path: c.str('track'),
                  onPick: () => c.pick(FileType.audio, (p) => c.set('track', p)),
                ),
                MFileRow(
                  label: 'Preview audio (≤ 45 s)*',
                  path: c.str('track_pre'),
                  onPick: () =>
                      c.pick(FileType.audio, (p) => c.set('track_pre', p)),
                ),
              ],
            ),
          ],
        ),
        MSection(
          title: 'Music videos (optional, up to 2)',
          rows: <Widget>[
            for (final mv in c.mvs) ...<Widget>[
              MChoice(
                key: ValueKey<(Object, String)>((mv, 'kind')),
                title: 'Type',
                value: '${mv['kind']}',
                options: kMvTypes,
                onSelect: (v) => c.setRow(mv, 'kind', v),
              ),
              MPad(
                key: ObjectKey(mv),
                children: <Widget>[
                  MFileRow(
                    path: '${mv['path'] ?? ''}',
                    onPick: () =>
                        c.pick(FileType.video, (p) => c.setRow(mv, 'path', p)),
                    onClear: () => c.removeMv(mv),
                  ),
                ],
              ),
            ],
            if (c.mvs.length < kMaxMvs)
              MPad(
                children: <Widget>[
                  MButton(
                    onPressed: c.addMv,
                    child: const Text('+ Add music video'),
                  ),
                ],
              ),
          ],
        ),
        MSection(
          title: 'Charts',
          rows: <Widget>[
            const MPad(
              children: <Widget>[
                MHint(
                  'Formats: .sus, .usc, .mmws, .ccmmws, .unchmmws, .pjsk, '
                  '.bdon, Next SEKAI / Chart Cyanvas LevelData (.json, '
                  '.json.gz, .nsld, .gz). Combo is automatic.',
                ),
              ],
            ),
            for (final chart in c.charts) ...<Widget>[
              MChoice(
                key: ValueKey<(Object, String)>((chart, 'difficulty')),
                title: 'Difficulty',
                value: '${chart['difficulty']}',
                options: kDifficulties,
                onSelect: (v) => c.setRow(chart, 'difficulty', v),
              ),
              MPad(
                key: ObjectKey(chart),
                children: <Widget>[
                  MTextField(
                    value: '${chart['level'] ?? '1'}',
                    label: 'Level 1–99',
                    number: true,
                    onChanged: (v) => c.setRow(chart, 'level', v),
                  ),
                  MHint('combo ${chart['combo'] ?? '-'}'),
                  MFileRow(
                    label: 'Chart file',
                    path: '${chart['path'] ?? ''}',
                    onPick: () => c.pickChart(chart),
                    onClear: () => c.removeChart(chart),
                  ),
                ],
              ),
            ],
            if (c.charts.length < kMaxCharts)
              MPad(
                children: <Widget>[
                  MButton(
                    onPressed: c.addChart,
                    child: const Text('+ Add chart'),
                  ),
                ],
              ),
          ],
        ),
        MSection(
          title: 'Vocals',
          rows: <Widget>[
            MPad(
              children: <Widget>[
                const MHint(
                  'Alt vocals (covers). Leave empty for a single-vocal song. '
                  'If you add alt vocals, name the DEFAULT vocal first (it '
                  'uses the main track + jacket).',
                ),
                MTextField(
                  value: c.str('default_vocal_name'),
                  label: 'Default vocal name',
                  onChanged: (v) => c.set('default_vocal_name', v),
                ),
              ],
            ),
            MChoice(
              title: 'Default vocal type',
              value: c.str('default_vocal_type'),
              options: kVocalTypes,
              onSelect: (v) => c.set('default_vocal_type', v),
            ),
            for (var i = 0; i < c.altVocals.length; i++)
              ..._altVocalRows(context, c, c.altVocals[i], i),
            MPad(
              children: <Widget>[
                MButton(
                  onPressed: c.addAltVocal,
                  child: const Text('+ Add alt vocal'),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _altVocalRows(
    BuildContext context,
    HyoshiController c,
    Map<String, dynamic> v,
    int index,
  ) {
    return <Widget>[
        MPad(
          key: ObjectKey(v),
          children: <Widget>[
            Text(
              'Alt vocal ${index + 1}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            MTextField(
              value: '${v['name'] ?? ''}',
              label: 'Name',
              onChanged: (t) => c.setRow(v, 'name', t),
            ),
            MTextField(
              value: '${v['vocals'] ?? ''}',
              label: 'Vocals',
              onChanged: (t) => c.setRow(v, 'vocals', t),
            ),
          ],
        ),
        MChoice(
          key: ValueKey<(Object, String)>((v, 'type')),
          title: 'Vocal type',
          value: '${v['vocal_type'] ?? 'original_song'}',
          options: kVocalTypes,
          onSelect: (t) => c.setRow(v, 'vocal_type', t),
        ),
        MPad(
          key: ValueKey<(Object, String)>((v, 'files')),
          children: <Widget>[
            MFileRow(
              label: 'Audio',
              path: '${v['audio'] ?? ''}',
              onPick: () => c.pick(FileType.audio, (p) => c.setRow(v, 'audio', p)),
            ),
            MFileRow(
              label: 'Preview',
              path: '${v['preview'] ?? ''}',
              onPick: () =>
                  c.pick(FileType.audio, (p) => c.setRow(v, 'preview', p)),
            ),
            MFileRow(
              label: 'Jacket (optional)',
              path: '${v['jacket'] ?? ''}',
              onPick: () => c.pick(FileType.image, (p) => c.setRow(v, 'jacket', p)),
              onClear: () => c.setRow(v, 'jacket', ''),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => c.removeAltVocal(v),
                child: const Text('Remove alt vocal'),
              ),
            ),
          ],
        ),
    ];
  }
}
