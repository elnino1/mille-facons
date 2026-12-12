import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'monster.dart';
import 'ui/app_theme.dart';

/// Where the face and accessories go for each family (200 x 200 canvas).
class _Anchors {
  const _Anchors({
    required this.eye,
    required this.mouth,
    required this.top,
    required this.headW,
    required this.neck,
    required this.neckW,
    this.eyeScale = 1,
  });
  final Offset eye;
  final Offset mouth;
  final Offset top;
  final double headW;
  final Offset neck;
  final double neckW;
  final double eyeScale;
}

const _anchors = {
  MonsterFamily.rond: _Anchors(
    eye: Offset(100, 104), mouth: Offset(100, 140), top: Offset(100, 46),
    headW: 120, neck: Offset(100, 168), neckW: 100,
  ),
  MonsterFamily.montagne: _Anchors(
    eye: Offset(100, 128), mouth: Offset(100, 152), top: Offset(100, 34),
    headW: 76, neck: Offset(100, 168), neckW: 110, eyeScale: 0.85,
  ),
  MonsterFamily.dragon: _Anchors(
    eye: Offset(100, 108), mouth: Offset(100, 142), top: Offset(100, 58),
    headW: 110, neck: Offset(100, 170), neckW: 92,
  ),
};

Color _shade(Color c, double amount) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
}

Path _bodyPath(MonsterFamily family) {
  switch (family) {
    case MonsterFamily.rond:
      return Path()..addOval(Rect.fromCenter(center: const Offset(100, 112), width: 150, height: 136));
    case MonsterFamily.montagne:
      return Path()
        ..moveTo(100, 26)
        ..cubicTo(122, 26, 142, 74, 172, 150)
        ..quadraticBezierTo(182, 176, 156, 176)
        ..lineTo(44, 176)
        ..quadraticBezierTo(18, 176, 28, 150)
        ..cubicTo(58, 74, 78, 26, 100, 26)
        ..close();
    case MonsterFamily.dragon:
      return Path()..addOval(Rect.fromCenter(center: const Offset(100, 118), width: 134, height: 126));
  }
}

class MonsterPainter extends CustomPainter {
  const MonsterPainter(this.config, {this.accessory, this.silhouette = false});

  final MonsterConfig config;

  /// Overrides the equipped accessory (used by the collection previews).
  final Accessory? accessory;

  /// Draws a flat grey shape (locked items).
  final bool silhouette;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 200, size.height / 200);
    final base = silhouette ? const Color(0xFFCFCBC0) : config.color;
    final dark = _shade(base, -0.12);
    final light = _shade(base, 0.10);
    final a = _anchors[config.family]!;
    final body = _bodyPath(config.family);

    // Ground shadow.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 182), width: 120, height: 14),
      Paint()..color = const Color(0x14000000),
    );

    if (config.family == MonsterFamily.dragon) _paintDragonBack(canvas, base, dark);
    if (!silhouette) _paintFur(canvas, body, base, dark);
    canvas.drawPath(body, Paint()..color = base);

    if (config.family == MonsterFamily.montagne) _paintRocks(canvas, body, dark);
    if (config.family != MonsterFamily.montagne) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(100, config.family == MonsterFamily.rond ? 140 : 144), width: 80, height: 56),
        Paint()..color = light.withValues(alpha: 0.6),
      );
    }
    if (!silhouette) {
      _paintFace(canvas, a);
      final acc = accessory ?? config.accessory;
      if (acc != null) _paintAccessory(canvas, acc, a);
    }
    canvas.restore();
  }

  void _paintDragonBack(Canvas canvas, Color base, Color dark) {
    final wing = Paint()..color = dark;
    for (final dir in [-1.0, 1.0]) {
      final x = 100 + dir * 62;
      final p = Path()
        ..moveTo(x, 96)
        ..quadraticBezierTo(x + dir * 40, 58, x + dir * 38, 112)
        ..quadraticBezierTo(x + dir * 24, 104, x + dir * 22, 124)
        ..quadraticBezierTo(x + dir * 10, 112, x, 126)
        ..close();
      canvas.drawPath(p, wing);
    }
    // Tail.
    final tail = Path()
      ..moveTo(150, 150)
      ..quadraticBezierTo(190, 158, 186, 124);
    canvas.drawPath(
      tail,
      Paint()
        ..color = base
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round,
    );
    final tip = Path()
      ..moveTo(178, 126)
      ..lineTo(186, 104)
      ..lineTo(196, 126)
      ..close();
    canvas.drawPath(tip, Paint()..color = dark);
  }

  void _paintRocks(Canvas canvas, Path body, Color dark) {
    canvas.save();
    canvas.clipPath(body);
    canvas.drawPath(
      Path()
        ..moveTo(100, 20)
        ..lineTo(200, 190)
        ..lineTo(100, 190)
        ..close(),
      Paint()..color = const Color(0x12000000),
    );
    // Snowy peak.
    canvas.drawPath(
      Path()
        ..moveTo(100, 20)
        ..lineTo(128, 68)
        ..lineTo(114, 62)
        ..lineTo(104, 76)
        ..lineTo(92, 62)
        ..lineTo(76, 72)
        ..lineTo(72, 62)
        ..close(),
      Paint()..color = const Color(0xF2FFFFFF),
    );
    final rock = Paint()..color = dark.withValues(alpha: 0.5);
    canvas.drawOval(Rect.fromCenter(center: const Offset(60, 160), width: 22, height: 12), rock);
    canvas.drawOval(Rect.fromCenter(center: const Offset(146, 150), width: 18, height: 10), rock);
    canvas.restore();
  }

  void _paintFur(Canvas canvas, Path body, Color base, Color dark) {
    if (config.fur == Fur.none) return;
    final centre = body.getBounds().center;
    final isShort = config.fur == Fur.short;
    final stroke = Paint()
      ..color = dark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = dark;
    for (final metric in body.computeMetrics()) {
      final step = isShort ? 9.0 : 20.0;
      for (double d = 4; d < metric.length; d += step) {
        final tangent = metric.getTangentForOffset(d);
        if (tangent == null) continue;
        final p = tangent.position;
        if (p.dy > 168) continue; // keep the base clean
        var n = Offset(-tangent.vector.dy, tangent.vector.dx);
        if ((p - centre).dx * n.dx + (p - centre).dy * n.dy < 0) n = -n;
        if (isShort) {
          canvas.drawLine(p - n * 2, p + n * 8, stroke);
        } else {
          final t = tangent.vector;
          final tri = Path()
            ..moveTo(p.dx - t.dx * 7 - n.dx * 2, p.dy - t.dy * 7 - n.dy * 2)
            ..lineTo(p.dx + n.dx * 15, p.dy + n.dy * 15)
            ..lineTo(p.dx + t.dx * 7 - n.dx * 2, p.dy + t.dy * 7 - n.dy * 2)
            ..close();
          canvas.drawPath(tri, fill);
        }
      }
    }
  }

  static const _eyeLayouts = <int, List<Offset>>{
    1: [Offset(0, 0)],
    2: [Offset(-1, 0), Offset(1, 0)],
    3: [Offset(-1.6, 0.3), Offset(0, -0.4), Offset(1.6, 0.3)],
    4: [Offset(-3, 0.2), Offset(-1, -0.2), Offset(1, -0.2), Offset(3, 0.2)],
    5: [Offset(-1.8, -0.9), Offset(0, -1.2), Offset(1.8, -0.9), Offset(-0.9, 1.0), Offset(0.9, 1.0)],
  };
  static const _eyeUnit = <int, double>{1: 20, 2: 20, 3: 16, 4: 13, 5: 15};
  static const _eyeRadius = <int, double>{1: 16, 2: 12.5, 3: 10.5, 4: 9, 5: 8.5};

  void _paintFace(Canvas canvas, _Anchors a) {
    final n = config.eyes.clamp(minEyes, maxEyes);
    final u = _eyeUnit[n]! * a.eyeScale;
    final r = _eyeRadius[n]! * a.eyeScale;
    for (final o in _eyeLayouts[n]!) {
      final c = a.eye + o * u;
      canvas.drawCircle(c, r, Paint()..color = Colors.white);
      canvas.drawCircle(c + Offset(0, r * 0.1), r * 0.5, Paint()..color = const Color(0xFF2E3A4B));
      canvas.drawCircle(c + Offset(r * 0.15, -r * 0.15), r * 0.16, Paint()..color = Colors.white);
    }
    final mouth = Path()
      ..moveTo(a.mouth.dx - 16, a.mouth.dy - 3)
      ..quadraticBezierTo(a.mouth.dx, a.mouth.dy + 14, a.mouth.dx + 16, a.mouth.dy - 3);
    canvas.drawPath(
      mouth,
      Paint()
        ..color = const Color(0xFF2E3A4B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round,
    );
    final cheek = Paint()..color = const Color(0x33E8837A);
    canvas.drawCircle(a.mouth + const Offset(-36, -6), 7, cheek);
    canvas.drawCircle(a.mouth + const Offset(36, -6), 7, cheek);
  }

  void _paintAccessory(Canvas canvas, Accessory acc, _Anchors a) {
    final x = a.top.dx;
    switch (acc) {
      case Accessory.cap:
        final y0 = a.top.dy + 18;
        final w = a.headW * 0.78;
        canvas.drawPath(
          Path()
            ..addArc(Rect.fromCenter(center: Offset(x, y0), width: w, height: 64), math.pi, math.pi)
            ..close(),
          Paint()..color = const Color(0xFF4F7CAC),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x - 4, y0 - 4, w * 0.62, 9), const Radius.circular(5)),
          Paint()..color = const Color(0xFF3F668F),
        );
        canvas.drawCircle(Offset(x, y0 - 32), 4, Paint()..color = const Color(0xFF3F668F));
      case Accessory.headphones:
        final cy = a.eye.dy - 4;
        final rx = a.headW / 2 + 7;
        final ry = cy - a.top.dy + 4;
        canvas.drawArc(
          Rect.fromCenter(center: Offset(x, cy), width: rx * 2, height: ry * 2),
          math.pi,
          math.pi,
          false,
          Paint()
            ..color = const Color(0xFF3A4556)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 8
            ..strokeCap = StrokeCap.round,
        );
        for (final dir in [-1.0, 1.0]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(x + dir * rx, cy + 8), width: 22, height: 38),
              const Radius.circular(10),
            ),
            Paint()..color = const Color(0xFFE0746A),
          );
        }
      case Accessory.glasses:
        final ring = Paint()
          ..color = const Color(0xFF2E3A4B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5;
        final lens = Paint()..color = const Color(0x33FFFFFF);
        if (config.eyes == 1) {
          canvas.drawCircle(a.eye, 24, lens);
          canvas.drawCircle(a.eye, 24, ring);
        } else {
          final dx = config.eyes >= 4 ? 34.0 : 24.0;
          final rr = config.eyes >= 4 ? 28.0 : 21.0;
          for (final dir in [-1.0, 1.0]) {
            canvas.drawCircle(a.eye + Offset(dir * dx, 0), rr, lens);
            canvas.drawCircle(a.eye + Offset(dir * dx, 0), rr, ring);
          }
          canvas.drawLine(a.eye + Offset(-dx + rr, 0), a.eye + Offset(dx - rr, 0), ring);
        }
      case Accessory.crown:
        final y = a.top.dy + 12;
        final w = a.headW * 0.6;
        final p = Path()
          ..moveTo(x - w / 2, y)
          ..lineTo(x - w / 2, y - 22)
          ..lineTo(x - w / 4, y - 10)
          ..lineTo(x, y - 28)
          ..lineTo(x + w / 4, y - 10)
          ..lineTo(x + w / 2, y - 22)
          ..lineTo(x + w / 2, y)
          ..close();
        canvas.drawPath(p, Paint()..color = AppColors.gold);
        canvas.drawRect(Rect.fromLTWH(x - w / 2, y - 6, w, 6), Paint()..color = const Color(0xFFD19E2C));
        canvas.drawCircle(Offset(x, y - 28), 3.5, Paint()..color = const Color(0xFFE0746A));
      case Accessory.scarf:
        final y = a.neck.dy - 8;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, y), width: a.neckW, height: 20),
            const Radius.circular(10),
          ),
          Paint()..color = const Color(0xFFD9695F),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x + a.neckW * 0.18, y + 4, 20, 36),
            const Radius.circular(8),
          ),
          Paint()..color = const Color(0xFFC95A50),
        );
        final stripe = Paint()..color = const Color(0x66FFFFFF);
        canvas.drawRect(Rect.fromLTWH(x + a.neckW * 0.18, y + 18, 20, 4), stripe);
        canvas.drawRect(Rect.fromLTWH(x - a.neckW * 0.3, y - 3, 4, 8), stripe);
        canvas.drawRect(Rect.fromLTWH(x + a.neckW * 0.05, y - 3, 4, 8), stripe);
      case Accessory.bowtie:
        final y = a.neck.dy - 6;
        final paint = Paint()..color = const Color(0xFF9A6BB5);
        for (final dir in [-1.0, 1.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(x, y)
              ..lineTo(x + dir * 28, y - 15)
              ..lineTo(x + dir * 28, y + 15)
              ..close(),
            paint,
          );
        }
        canvas.drawCircle(Offset(x, y), 7, Paint()..color = const Color(0xFF7E4F9A));
      case Accessory.horns:
        final y = a.top.dy + 16;
        for (final dir in [-1.0, 1.0]) {
          final x0 = x + dir * a.headW * 0.3;
          final p = Path()
            ..moveTo(x0 - dir * 9, y)
            ..quadraticBezierTo(x0 + dir * 2, y - 12, x0 + dir * 22, y - 34)
            ..quadraticBezierTo(x0 + dir * 20, y - 8, x0 + dir * 9, y + 2)
            ..close();
          canvas.drawPath(p, Paint()..color = AppColors.gold);
        }
    }
  }

  @override
  bool shouldRepaint(MonsterPainter old) =>
      old.config != config || old.accessory != accessory || old.silhouette != silhouette;
}

/// Draws a monster at a given square [size].
class MonsterView extends StatelessWidget {
  const MonsterView({
    super.key,
    required this.config,
    this.size = 200,
    this.accessory,
    this.silhouette = false,
  });

  final MonsterConfig config;
  final double size;
  final Accessory? accessory;
  final bool silhouette;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Ton monstre',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: MonsterPainter(config, accessory: accessory, silhouette: silhouette)),
      ),
    );
  }
}

/// Grayscale helper kept here to avoid importing dart:ui everywhere.
Widget greyedOut(Widget child) => Opacity(
      opacity: 0.55,
      child: ColorFiltered(
        colorFilter: const ColorFilter.mode(Color(0xFFBDBDBD), BlendMode.modulate),
        child: child,
      ),
    );

