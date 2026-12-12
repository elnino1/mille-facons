import 'package:material_ui/material_ui.dart';

import '../../shared/ui/app_theme.dart';

/// Two hands, palms toward the viewer, thumbs toward the middle. Each hand has
/// 5 fingers counted thumb first. [leftUp] / [rightUp] are the numbers of
/// raised fingers (0..5); the others are folded: only their knuckles show on
/// the top edge of the palm. With [highlightDown] the knuckles of the folded
/// fingers are blue.
class HandsView extends StatelessWidget {
  const HandsView({
    super.key,
    required this.leftUp,
    required this.rightUp,
    this.width = 360,
    this.highlightDown = false,
  });

  /// Value 0..10: the left hand fills first.
  factory HandsView.value(int value, {Key? key, double width = 360, bool highlightDown = false}) {
    final v = value.clamp(0, 10);
    return HandsView(
      key: key,
      leftUp: v >= 5 ? 5 : v,
      rightUp: v > 5 ? v - 5 : 0,
      width: width,
      highlightDown: highlightDown,
    );
  }

  final int leftUp;
  final int rightUp;
  final double width;
  final bool highlightDown;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${leftUp + rightUp} doigts levés',
      child: SizedBox(
        width: width,
        height: width * HandsPainter.aspect,
        child: CustomPaint(painter: HandsPainter(leftUp.clamp(0, 5), rightUp.clamp(0, 5), highlightDown)),
      ),
    );
  }
}

/// Draws two natural-looking hands (see [HandsView]). Each hand is ONE
/// silhouette (union of the palm, the raised fingers and the knuckle bumps), so
/// fingers flow into the palm with no inner outline. Public so a test can
/// render it.
class HandsPainter extends CustomPainter {
  HandsPainter(this.left, this.right, this.highlightDown);
  final int left;
  final int right;
  final bool highlightDown;

  // One hand is drawn in a 128 x 156 box, thumb on the left (palm facing us).
  static const _handW = 128.0;
  static const _handH = 156.0;
  static const _gap = 10.0;
  static const _totalW = _handW * 2 + _gap;
  static const aspect = _handH / _totalW;

  // Index, middle, ring, pinky: base x, base y, spread angle (radians, + = to
  // the right), length, width.
  static const _fingers = [
    (x: 52.0, angle: -0.13, length: 62.0, width: 17.0),
    (x: 70.0, angle: -0.03, length: 70.0, width: 17.5),
    (x: 88.0, angle: 0.08, length: 62.0, width: 17.0),
    (x: 104.0, angle: 0.2, length: 47.0, width: 15.0),
  ];
  static const _fingerBaseY = 86.0;
  static const _knuckleTop = [72.0, 70.0, 72.0, 77.0];

  static const _outline = Color(0xFFBF946F);

  /// A finger standing on [base], leaning by [angle] (0 = straight up), a bit
  /// narrower at the tip than at the base.
  static Path _capsule(Offset base, double angle, double length, double width, {double taper = 0.86}) {
    final r = width * taper / 2;
    final p = Path()
      ..moveTo(-width / 2, 22)
      ..lineTo(-width / 2, 0)
      ..lineTo(-r, -length + r)
      ..arcToPoint(Offset(r, -length + r), radius: Radius.circular(r))
      ..lineTo(width / 2, 0)
      ..lineTo(width / 2, 22)
      ..close();
    final m = Matrix4.identity()
      ..translateByDouble(base.dx, base.dy, 0, 1)
      ..rotateZ(angle);
    return p.transform(m.storage);
  }

  /// The palm: taller than wide, narrowing to the wrist.
  static Path _palm() => Path()
    ..moveTo(52, 156)
    ..cubicTo(41, 140, 36, 118, 39, 98)
    ..cubicTo(40, 92, 42, 86, 45, 80)
    ..lineTo(108, 80)
    ..cubicTo(111, 88, 114, 96, 113, 104)
    ..cubicTo(115, 126, 110, 142, 98, 156)
    ..close();

  Path _silhouette(int up) {
    var shape = _palm();
    void add(Path p) => shape = Path.combine(PathOperation.union, shape, p);
    for (var i = 0; i < 4; i++) {
      final f = _fingers[i];
      if (up > i + 1) {
        add(_capsule(Offset(f.x, _fingerBaseY), f.angle, f.length, f.width));
      } else {
        // Folded: a knuckle bump on the top edge of the palm.
        add(Path()
          ..addRRect(RRect.fromRectAndRadius(
            Rect.fromLTWH(f.x - f.width / 2, _knuckleTop[i], f.width, 26),
            Radius.circular(f.width / 2),
          )));
      }
    }
    // Thumb: lower on the side, angled outwards.
    if (up >= 1) {
      add(_capsule(const Offset(52, 128), -0.95, 60, 21, taper: 0.9));
    } else {
      add(Path()
        ..addOval(Rect.fromCenter(center: const Offset(44, 116), width: 24, height: 38)));
    }
    return shape;
  }

  /// Soft patches on the knuckles of the folded fingers (and the folded thumb).
  List<Path> _foldedPatches(int up) {
    final patches = <Path>[];
    for (var i = 0; i < 4; i++) {
      if (up > i + 1) continue;
      final f = _fingers[i];
      patches.add(Path()
        ..addOval(Rect.fromCenter(center: Offset(f.x, _knuckleTop[i] + 9), width: f.width - 3, height: 15)));
    }
    if (up < 1) {
      patches.add(Path()..addOval(Rect.fromCenter(center: const Offset(46, 117), width: 16, height: 26)));
    }
    return patches;
  }

  void _hand(Canvas canvas, int up) {
    final shape = _silhouette(up);
    canvas.drawPath(shape, Paint()..color = AppColors.skin);
    final patchColor = highlightDown ? AppColors.ten.withValues(alpha: 0.85) : AppColors.skinDown;
    canvas.save();
    canvas.clipPath(shape);
    for (final p in _foldedPatches(up)) {
      canvas.drawPath(p, Paint()..color = patchColor);
    }
    canvas.restore();
    canvas.drawPath(
      shape,
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / _totalW;
    canvas.scale(s, s);
    // Left hand: mirrored so that its thumb points toward the middle.
    canvas.save();
    canvas.translate(_handW, 0);
    canvas.scale(-1, 1);
    _hand(canvas, left);
    canvas.restore();
    canvas.save();
    canvas.translate(_handW + _gap, 0);
    _hand(canvas, right);
    canvas.restore();
  }

  @override
  bool shouldRepaint(HandsPainter old) =>
      old.left != left || old.right != right || old.highlightDown != highlightDown;
}
