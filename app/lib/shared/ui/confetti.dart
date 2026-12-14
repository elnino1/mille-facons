import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// Soft pastel and Montessori colors (units green, tens blue, hundreds red).
const confettiColors = <Color>[
  AppColors.unit,
  AppColors.ten,
  AppColors.hundred,
  AppColors.warm,
  Color(0xFFB9A4DE),
  Color(0xFFF0A9B6),
];

class _Piece {
  _Piece(math.Random r)
      : x = r.nextDouble(),
        phase = r.nextDouble(),
        speed = 0.6 + r.nextDouble() * 0.6,
        size = 8 + r.nextDouble() * 9,
        spin = (r.nextDouble() - 0.5) * 8,
        sway = 6 + r.nextDouble() * 16,
        color = confettiColors[r.nextInt(confettiColors.length)],
        round = r.nextBool();
  final double x, phase, speed, size, spin, sway;
  final Color color;
  final bool round;
}

/// Confetti falling over the whole area. With [animate] false (reduced
/// motion) the pieces are frozen in a festive static layout.
class Confetti extends StatefulWidget {
  const Confetti({super.key, required this.animate, this.count = 48});
  final bool animate;
  final int count;

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 7));
  late final List<_Piece> _pieces = () {
    final r = math.Random(11);
    return [for (var i = 0; i < widget.count; i++) _Piece(r)];
  }();

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat();
  }

  @override
  void didUpdateWidget(Confetti old) {
    super.didUpdateWidget(old);
    if (widget.animate && !_c.isAnimating) _c.repeat();
    if (!widget.animate && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            key: const ValueKey('confetti'),
            painter: _ConfettiPainter(_pieces, widget.animate ? _c.value : 0.35),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.t);
  final List<_Piece> pieces;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in pieces) {
      final fall = (p.phase + t * p.speed) % 1.0;
      final y = fall * (size.height + 40) - 20;
      final x = p.x * size.width + math.sin((fall + p.phase) * 2 * math.pi) * p.sway;
      final paint = Paint()..color = p.color.withValues(alpha: 0.85);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * fall * math.pi);
      if (p.round) {
        canvas.drawCircle(Offset.zero, p.size * 0.45, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.55), const Radius.circular(2)),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
