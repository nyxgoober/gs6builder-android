import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../widgets/m_kit.dart';

/// One button of a [HyoshiAlert].
class AlertAction {
  const AlertAction(this.label, this.onPressed, {this.primary = false});

  final String label;
  final VoidCallback? onPressed;
  final bool primary;
}

/// An alert in whichever interface style is on. Open it with
/// [showHyoshiDialog].
class HyoshiAlert extends StatelessWidget {
  const HyoshiAlert({
    super.key,
    this.title,
    required this.content,
    required this.actions,
  });

  final String? title;
  final Widget content;

  /// In Material order: dismiss first, confirm last.
  final List<AlertAction> actions;

  @override
  Widget build(BuildContext context) {
    if (HyoshiGlassMode.of(context)) {
      return HyoshiGlassAlert(
        title: title,
        content: content,
        actions: <Widget>[
          for (final a in actions.reversed)
            MButton(
              primary: a.primary,
              onPressed: a.onPressed,
              child: Text(a.label),
            ),
        ],
      );
    }
    return AlertDialog(
      title: title == null ? null : Text(title!),
      content: SingleChildScrollView(child: content),
      actions: <Widget>[
        for (final a in actions)
          TextButton(onPressed: a.onPressed, child: Text(a.label)),
      ],
    );
  }
}

/// A modal bottom sheet. In the liquid style it is a floating pane of frosted
/// glass: a plain blur rather than a lens, whose cost grows with every pixel
/// of a surface this large.
Future<T?> showHyoshiSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
}) {
  final liquid = HyoshiGlassMode.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    showDragHandle: !liquid,
    backgroundColor: liquid ? Colors.transparent : null,
    elevation: liquid ? 0 : null,
    builder: !liquid
        ? builder
        : (context) => HyoshiGlassSurface(
            clarity: 0.2,
            radius: 32,
            margin: EdgeInsets.fromLTRB(
              8,
              0,
              8,
              8 + MediaQuery.paddingOf(context).bottom,
            ),
            child: CustomPaint(
              foregroundPainter: GlassRimPainter(
                radius: 32,
                brightness: Theme.of(context).brightness,
              ),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Center(
                      child: Container(
                        width: 32,
                        height: 4,
                        margin: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.onSurfaceVariant
                              .withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Flexible(child: builder(context)),
                  ],
                ),
              ),
            ),
          ),
  );
}
