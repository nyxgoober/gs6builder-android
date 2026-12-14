import 'package:material_ui/material_ui.dart';

import 'glass_mode.dart';
import 'glass_rim.dart';

const double _radius = 24;

/// A text field that turns into a glass capsule in the liquid style: a
/// translucent fill, the shared rim, and a ring while focused. No backdrop
/// read, so a page full of fields still scrolls cheaply.
class HyoshiTextField extends StatefulWidget {
  const HyoshiTextField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.label,
    this.helper,
    this.keyboardType,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String? label;
  final String? helper;
  final TextInputType? keyboardType;
  final bool autofocus;

  @override
  State<HyoshiTextField> createState() => _HyoshiTextFieldState();
}

class _HyoshiTextFieldState extends State<HyoshiTextField> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final liquid = HyoshiGlassMode.of(context);
    // Underline borders keep the floating label inside the capsule.
    final capsule = UnderlineInputBorder(
      borderRadius: BorderRadius.circular(_radius),
      borderSide: BorderSide.none,
    );
    final field = TextField(
      controller: widget.controller,
      onChanged: widget.onChanged,
      keyboardType: widget.keyboardType,
      autofocus: widget.autofocus,
      decoration: liquid
          ? InputDecoration(
              labelText: widget.label,
              filled: true,
              fillColor: scheme.onSurface.withValues(alpha: 0.08),
              border: capsule,
              enabledBorder: capsule,
              focusedBorder: capsule,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 12,
              ),
            )
          : InputDecoration(
              labelText: widget.label,
              helperText: widget.helper,
              helperMaxLines: 3,
              border: const OutlineInputBorder(),
            ),
    );
    if (!liquid) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: (focused) => setState(() => _focused = focused),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_radius),
              border: _focused
                  ? Border.all(color: scheme.primary, width: 2)
                  : null,
            ),
            child: CustomPaint(
              foregroundPainter: GlassRimPainter(
                radius: _radius,
                brightness: theme.brightness,
              ),
              child: field,
            ),
          ),
        ),
        // Outside the capsule, so the rim hugs the input only.
        if (widget.helper != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: Text(
              widget.helper!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
