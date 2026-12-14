import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../shared/monster.dart';
import '../../shared/monster_painter.dart';
import '../../shared/ui/app_theme.dart';

/// Number line 0..10 with a monster standing on a position, an optional big
/// jump drawn as an arc with its length, and optional small hops of 1.
class NumberLine extends StatelessWidget {
  const NumberLine({
    super.key,
    required this.monster,
    required this.from,
    this.to = 10,
    this.progress = 0,
    this.showArc = false,
    this.showHops = false,
    this.width = 540,
  });

  final MonsterConfig monster;

  /// Where the monster stands before the jump.
  final int from;
  final int to;

  /// 0..1: how far the monster has jumped from [from] to [to].
  final double progress;
  final bool showArc;
  final bool showHops;
  final double width;

  static const margin = 34.0;
  static const height = 230.0;
  static const lineY = 176.0;
  static const monsterSize = 70.0;

  double x(num v) => margin + (width - 2 * margin) * v / 10;

  @override
  Widget build(BuildContext context) {
    final pos = from + (to - from) * progress;
    final lift = math.sin(math.pi * progress) * 56;
    return Semantics(
      label: 'Droite de 0 à 10, le monstre est sur $from',
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _LinePainter(this),
              ),
            ),
            Positioned(
              key: const ValueKey('line-monster'),
              left: x(pos) - monsterSize / 2,
              top: lineY - monsterSize - 4 - lift,
              child: MonsterView(config: monster.copyWith(clearAccessory: true), size: monsterSize),
            ),
            if (showArc && progress >= 1)
              Positioned(
                left: x((from + to) / 2) - 40,
                top: 24,
                width: 80,
                child: Container(
                  key: const ValueKey('arc-label'),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.questionSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.question.withValues(alpha: 0.5), width: 2),
                  ),
                  child: Text(
                    '+${to - from}',
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.question),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.line);
  final NumberLine line;

  void _text(Canvas canvas, String t, Offset center, double size, Color color, {FontWeight w = FontWeight.w700}) {
    final tp = TextPainter(
      text: TextSpan(text: t, style: TextStyle(fontFamily: appFontFamily, fontSize: size, fontWeight: w, color: color)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  void _arc(Canvas canvas, double x0, double x1, double h, Paint paint) {
    final mid = (x0 + x1) / 2;
    final p = Path()
      ..moveTo(x0, NumberLine.lineY)
      ..quadraticBezierTo(mid, NumberLine.lineY - h * 2, x1, NumberLine.lineY);
    canvas.drawPath(p, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final y = NumberLine.lineY;
    canvas.drawLine(
      Offset(line.x(0) - 12, y),
      Offset(line.x(10) + 12, y),
      Paint()
        ..color = AppColors.inkSoft
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    for (var i = 0; i <= 10; i++) {
      final isTarget = i == line.to;
      canvas.drawLine(
        Offset(line.x(i), y - 9),
        Offset(line.x(i), y + 9),
        Paint()
          ..color = AppColors.inkSoft
          ..strokeWidth = 3,
      );
      _text(canvas, '$i', Offset(line.x(i), y + 30), isTarget ? 30 : 26, isTarget ? AppColors.ink : AppColors.inkSoft);
    }
    if (line.showHops) {
      final hop = Paint()
        ..color = AppColors.warm
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      for (var i = line.from; i < line.to; i++) {
        _arc(canvas, line.x(i) + 3, line.x(i + 1) - 3, 14, hop);
        _text(canvas, '${i - line.from + 1}', Offset(line.x(i + 0.5), y - 36), 20, AppColors.ink);
      }
    }
    if (line.showArc && line.progress >= 1) {
      _arc(
        canvas,
        line.x(line.from),
        line.x(line.to),
        38,
        Paint()
          ..color = AppColors.question
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
      // Arrow head at the landing point.
      final tip = Offset(line.x(line.to), y);
      canvas.drawPath(
        Path()
          ..moveTo(tip.dx, tip.dy - 2)
          ..lineTo(tip.dx - 14, tip.dy - 14)
          ..lineTo(tip.dx + 2, tip.dy - 18)
          ..close(),
        Paint()..color = AppColors.question,
      );
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => true;
}
