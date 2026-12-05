import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// A page with the large bold heading used by the original builder.
///
/// The heading shrinks from 46 to 22 as the list scrolls, matching the
/// original app's collapsing top bar without needing a second app bar.
class HyoshiPage extends StatefulWidget {
  const HyoshiPage({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  State<HyoshiPage> createState() => _HyoshiPageState();
}

class _HyoshiPageState extends State<HyoshiPage> {
  final ValueNotifier<double> _collapse = ValueNotifier<double>(0);

  @override
  void dispose() {
    _collapse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ValueListenableBuilder<double>(
          valueListenable: _collapse,
          builder: (context, amount, _) {
            final height = ui.lerpDouble(148, 64, amount) ?? 64;
            final size = ui.lerpDouble(46, 22, amount) ?? 22;
            return Container(
              height: height,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  widget.title,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontSize: size,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            );
          },
        ),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification is ScrollUpdateNotification) {
                final progress =
                    (notification.metrics.pixels / 90).clamp(0.0, 1.0);
                if (progress != _collapse.value) _collapse.value = progress;
              }
              return false;
            },
            child: widget.child,
          ),
        ),
      ],
    );
  }
}
