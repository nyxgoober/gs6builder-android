// SPDX-License-Identifier: LGPL-3.0-only
//
// Derived from lib/widgets/app_alert_dialog.dart in Mornye
// (https://github.com/mornyeapp/mornye), Copyright 2026 zarzet, licensed under
// the GNU Lesser General Public License, version 3 only.
//
// Modified for Hyoshi (December 2026): only the phone glass alert and its
// scale-only route; actions are passed to Hyoshi's own buttons.
//
// This file stays under the LGPL-3.0. Hyoshi as a whole is distributed under
// the AGPL-3.0. See docs/THIRD_PARTY.md and third_party/mornye/.

import 'package:material_ui/material_ui.dart';

import 'glass_mode.dart';
import 'glass_panel.dart';

/// [showDialog], but in the liquid style the dialog scales in without fading.
/// A fading route draws into its own layer, which would hide the page from
/// the dialog's glass.
Future<T?> showHyoshiDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  if (!HyoshiGlassMode.of(context)) {
    return showDialog<T>(context: context, builder: builder);
  }
  final themes = InheritedTheme.capture(
    from: context,
    to: Navigator.of(context, rootNavigator: true).context,
  );
  return Navigator.of(context, rootNavigator: true).push<T>(
    _GlassDialogRoute<T>(
      pageBuilder: (context, _, _) => themes.wrap(Builder(builder: builder)),
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.3),
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 250),
    ),
  );
}

class _GlassDialogRoute<T> extends RawDialogRoute<T> {
  _GlassDialogRoute({
    required super.pageBuilder,
    required super.barrierDismissible,
    required super.barrierColor,
    required super.barrierLabel,
    required super.transitionDuration,
  });

  late final Animatable<double> _scale = Tween<double>(
    begin: 0.96,
    end: 1,
  ).chain(CurveTween(curve: Curves.easeOutCubic));

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => ScaleTransition(scale: animation.drive(_scale), child: child);
}

/// The glass alert: title, content, then full-width actions.
class HyoshiGlassAlert extends StatelessWidget {
  const HyoshiGlassAlert({
    super.key,
    this.title,
    required this.content,
    required this.actions,
  });

  final String? title;
  final Widget content;

  /// Buttons, most important first.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: HyoshiGlassPanel(
          radius: 32,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: <Widget>[
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 12,
                      children: <Widget>[
                        if (title != null)
                          Text(
                            title!,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        content,
                      ],
                    ),
                  ),
                ),
                ...actions,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
