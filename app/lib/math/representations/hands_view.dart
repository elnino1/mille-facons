import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import '../../shared/ui/app_theme.dart';

/// Two hands side by side, thumbs pointing outward (as a child sees their own
/// hands held up in front of them), drawn with the line-art images of
/// `assets/hands/` (see SOURCE.md there). Each hand shows 0..5 raised fingers.
/// The hand on the left of the screen is filled first (French counting: one
/// hand, then the other).
///
/// No image exists for a closed fist, so a hand with 0 fingers is an empty,
/// softly dashed slot of the same size.
///
/// With [ghostMissing], the missing fingers of every hand that is not full show
/// as a very faint full hand behind the raised fingers (or in place of the
/// empty slot).
class HandsView extends StatelessWidget {
  const HandsView({
    super.key,
    required this.leftUp,
    required this.rightUp,
    this.width = 360,
    this.ghostMissing = false,
  });

  /// Value 0..10: the left hand of the screen fills first.
  factory HandsView.value(int value, {Key? key, double width = 360, bool ghostMissing = false}) {
    final (first, second) = split(value);
    return HandsView(key: key, leftUp: first, rightUp: second, width: width, ghostMissing: ghostMissing);
  }

  /// Raised fingers on the left hand and on the right hand of the screen.
  final int leftUp;
  final int rightUp;
  final double width;
  final bool ghostMissing;

  /// Splits 0..10 into (first hand, second hand): the first one fills up to 5.
  static (int, int) split(int value) {
    final v = value.clamp(0, 10);
    return (v >= 5 ? 5 : v, v > 5 ? v - 5 : 0);
  }

  /// Size of one hand image (width / height), shared by all of them.
  static const handAspect = 322 / 344;
  static const _gapFraction = 0.04;

  /// Asset of a hand with [count] (1..5) raised fingers. The thumb is on the
  /// left side of the image when [thumbOnLeft], on the right side otherwise.
  static String assetPath(int count, {required bool thumbOnLeft}) {
    assert(count >= 1 && count <= 5, 'no image for $count fingers');
    return 'assets/hands/hand_${thumbOnLeft ? 'left' : 'right'}_thumb_$count.png';
  }

  /// Every asset used by this widget.
  static List<String> get allAssets => [
        for (final left in [true, false])
          for (var n = 1; n <= 5; n++) assetPath(n, thumbOnLeft: left),
      ];

  /// Height of the widget for a given [width].
  static double heightFor(double width) => handWidth(width) / handAspect;

  static double handWidth(double width) => width * (1 - _gapFraction) / 2;

  @override
  Widget build(BuildContext context) {
    final handW = handWidth(width);
    final handH = handW / handAspect;
    final left = leftUp.clamp(0, 5);
    final right = rightUp.clamp(0, 5);
    return Semantics(
      label: '${left + right} doigts levés',
      child: ExcludeSemantics(
        child: SizedBox(
          width: width,
          height: handH,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Thumbs point outward: the image whose thumb is on its left goes
              // on the left of the screen, the other one on the right.
              _hand(left, thumbOnLeft: true, w: handW, h: handH),
              _hand(right, thumbOnLeft: false, w: handW, h: handH),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hand(int count, {required bool thumbOnLeft, required double w, required double h}) {
    Widget image(int n, {double opacity = 1}) {
      final img = Image.asset(
        assetPath(n, thumbOnLeft: thumbOnLeft),
        width: w,
        height: h,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      );
      return opacity == 1 ? img : Opacity(opacity: opacity, child: img);
    }

    final ghost = ghostMissing && count < 5;
    return SizedBox(
      key: ValueKey('hand-${thumbOnLeft ? 'a' : 'b'}-$count'),
      width: w,
      height: h,
      child: Stack(
        children: [
          if (ghost) Positioned.fill(child: image(5, opacity: 0.2)),
          if (count >= 1)
            Positioned.fill(child: image(count))
          else if (!ghost)
            Positioned.fill(child: CustomPaint(key: const ValueKey('empty-slot'), painter: _EmptySlotPainter())),
        ],
      ),
    );
  }
}

/// A softly dashed rounded rectangle: "no fingers on this hand".
class _EmptySlotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(size.width * 0.12, size.height * 0.1, size.width * 0.76, size.height * 0.88);
    final path = Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(size.width * 0.18)));
    final paint = Paint()
      ..color = AppColors.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    const dash = 12.0;
    const gap = 9.0;
    for (final PathMetric m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += dash + gap) {
        canvas.drawPath(m.extractPath(d, (d + dash).clamp(0, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_EmptySlotPainter old) => false;
}
