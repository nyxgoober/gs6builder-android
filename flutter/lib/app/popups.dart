import 'package:material_ui/material_ui.dart';

import '../glass/glass.dart';
import '../widgets/m_kit.dart';
import 'shell_parts.dart';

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

/// A popup for content with its own heading. Wide windows get a centred
/// dialog, as Mornye does on computers; narrow ones get a modal bottom sheet.
/// The layout follows the window size only, never the backend.
///
/// In the liquid style the sheet is a floating pane of frosted glass: a plain
/// blur rather than a lens, whose cost grows with every pixel of a surface
/// this large.
Future<T?> showHyoshiSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
}) {
  final liquid = HyoshiGlassMode.of(context);
  if (MediaQuery.sizeOf(context).width >= kDesktopUiBreakpoint) {
    return showHyoshiDialog<T>(
      context: context,
      builder: (_) => _PopupCard(child: Builder(builder: builder)),
    );
  }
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

/// The surface of the wide-window form of [showHyoshiSheet].
class _PopupCard extends StatelessWidget {
  const _PopupCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final liquid = HyoshiGlassMode.of(context);
    // Stands in for the space the sheet's drag handle takes.
    final content = Padding(
      padding: const EdgeInsets.only(top: 24),
      child: child,
    );
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      backgroundColor: liquid ? Colors.transparent : null,
      surfaceTintColor: Colors.transparent,
      elevation: liquid ? 0 : null,
      clipBehavior: liquid ? Clip.none : Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SizedBox(
          width: double.infinity,
          child: liquid
              ? HyoshiGlassPanel(radius: 32, child: content)
              : content,
        ),
      ),
    );
  }
}
