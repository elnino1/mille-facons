import 'package:material_ui/material_ui.dart';

import '../../shared/ui/app_theme.dart';

/// Two hands, palms toward the viewer, thumbs toward the middle. Each hand has
/// 5 fingers counted thumb first. [leftUp] / [rightUp] are the numbers of
/// raised fingers (0..5); the others are drawn folded onto the palm (short,
/// darker stubs). With [highlightDown] the folded fingers are blue.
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

/// Draws two stylized hands (see [HandsView]). Public so a test can render it.
class HandsPainter extends CustomPainter {
  HandsPainter(this.left, this.right, this.highlightDown);
  final int left;
  final int right;
  final bool highlightDown;

  // One hand is drawn in a 116 x 130 box, thumb on the left (palm facing us).
  static const _handW = 116.0;
  static const _handH = 130.0;
  static const _gap = 12.0;
  static const _totalW = _handW * 2 + _gap;
  static const aspect = _handH / _totalW;

  static const _palm = Rect.fromLTWH(38, 62, 72, 60);
  static const _fingerW = 16.0;
  static const _fingerX = [47.0, 64.0, 81.0, 98.0]; // index, middle, ring, pinky
  static const _fingerLen = [52.0, 60.0, 53.0, 40.0];
  static const _outline = Color(0xFFC49A76);
  static const _foldedFill = AppColors.skinDown;

  Paint get _fill => Paint()..color = AppColors.skin;
  Paint get _line => Paint()
    ..color = _outline
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4
    ..strokeJoin = StrokeJoin.round;

  void _shape(Canvas canvas, RRect r, {Color? fill}) {
    canvas.drawRRect(r, fill == null ? _fill : (Paint()..color = fill));
    canvas.drawRRect(r, _line);
  }

  RRect _capsule(Rect r) => RRect.fromRectAndRadius(r, Radius.circular(r.width / 2));

  void _hand(Canvas canvas, int up) {
    final foldedFill = highlightDown ? AppColors.ten : _foldedFill;
    // Raised fingers sit behind the palm.
    for (var i = 1; i <= 4; i++) {
      if (up <= i) continue;
      final len = _fingerLen[i - 1];
      final x = _fingerX[i - 1];
      _shape(canvas, _capsule(Rect.fromLTWH(x - _fingerW / 2, 78 - len, _fingerW, len + 12)));
    }
    if (up >= 1) {
      canvas.save();
      canvas.translate(46, 108);
      canvas.rotate(-0.85);
      _shape(canvas, _capsule(const Rect.fromLTWH(-9, -46, 18, 56)));
      canvas.restore();
    }
    _shape(canvas, RRect.fromRectAndRadius(_palm, const Radius.circular(28)));
    // Folded fingers: short stubs curled onto the palm, darker, with a crease.
    for (var i = 1; i <= 4; i++) {
      if (up > i) continue;
      final x = _fingerX[i - 1];
      final r = _capsule(Rect.fromLTWH(x - _fingerW / 2, 66, _fingerW, 26));
      _shape(canvas, r, fill: foldedFill);
      canvas.drawArc(
        Rect.fromCenter(center: Offset(x, 80), width: 9, height: 7),
        0.2,
        2.7,
        false,
        _line..strokeWidth = 1.8,
      );
    }
    if (up < 1) {
      canvas.save();
      canvas.translate(58, 104);
      canvas.rotate(0.35);
      _shape(canvas, _capsule(const Rect.fromLTWH(-17, -9, 34, 18)), fill: foldedFill);
      canvas.restore();
    }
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
