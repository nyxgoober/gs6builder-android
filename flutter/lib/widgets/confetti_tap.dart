import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Taps needed to set the confetti off.
const int _kTaps = 10;

const List<Color> _colors = <Color>[
  Color(0xFFF44336),
  Color(0xFFFF9800),
  Color(0xFFFFEB3B),
  Color(0xFF4CAF50),
  Color(0xFF2196F3),
  Color(0xFF9C27B0),
  Color(0xFFE91E63),
];

/// Easter egg: every tenth tap on [child] bursts confetti out of its middle.
/// The burst is drawn in the root overlay, so a dialog cannot clip it.
class ConfettiTap extends StatefulWidget {
  const ConfettiTap({super.key, required this.child, this.onBurst});

  final Widget child;
  final VoidCallback? onBurst;

  @override
  State<ConfettiTap> createState() => _ConfettiTapState();
}

class _ConfettiTapState extends State<ConfettiTap> {
  int _taps = 0;

  void _onTap() {
    if (++_taps < _kTaps) return;
    _taps = 0;
    final overlay = Overlay.of(context, rootOverlay: true);
    final box = context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(
      box.size.center(Offset.zero),
      ancestor: overlay.context.findRenderObject(),
    );
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _Burst(
        origin: origin,
        onDone: () {
          entry.remove();
          entry.dispose();
        },
      ),
    );
    overlay.insert(entry);
    widget.onBurst?.call();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _onTap,
    child: widget.child,
  );
}

class _Piece {
  _Piece(math.Random random)
    // Mostly upwards, fanned out to both sides.
    : angle = -math.pi / 2 + (random.nextDouble() - 0.5) * math.pi * 1.5,
      speed = 180 + random.nextDouble() * 420,
      spin = (random.nextDouble() - 0.5) * 24,
      size = 6 + random.nextDouble() * 6,
      color = _colors[random.nextInt(_colors.length)];

  final double angle;
  final double speed;
  final double spin;
  final double size;
  final Color color;
}

class _Burst extends StatefulWidget {
  const _Burst({required this.origin, required this.onDone});

  final Offset origin;
  final VoidCallback onDone;

  @override
  State<_Burst> createState() => _BurstState();
}

class _BurstState extends State<_Burst> with SingleTickerProviderStateMixin {
  late final AnimationController _time = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  );
  late final List<_Piece> _pieces;

  @override
  void initState() {
    super.initState();
    final random = math.Random();
    _pieces = List<_Piece>.generate(100, (_) => _Piece(random));
    _time.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      child: CustomPaint(
        painter: _ConfettiPainter(_time, widget.origin, _pieces),
      ),
    ),
  );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.time, this.origin, this.pieces) : super(repaint: time);

  final Animation<double> time;
  final Offset origin;
  final List<_Piece> pieces;

  static const double _gravity = 700;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value * 2; // seconds
    final fade = ((1 - time.value) / 0.3).clamp(0.0, 1.0);
    final paint = Paint();
    for (final p in pieces) {
      final at =
          origin +
          Offset(
            math.cos(p.angle) * p.speed * t,
            math.sin(p.angle) * p.speed * t + _gravity * t * t / 2,
          );
      paint.color = p.color.withValues(alpha: fade);
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(p.spin * t)
        ..drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.55,
          ),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
