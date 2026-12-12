import 'package:material_ui/material_ui.dart';

import '../../shared/ui/app_theme.dart';

/// Two hands. Each hand has 5 fingers, thumb first (toward the middle).
/// [leftUp] / [rightUp] are the numbers of raised fingers (0..5).
/// With [highlightDown], lowered fingers are drawn as colored stubs.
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
        height: width * 0.56,
        child: CustomPaint(painter: _HandsPainter(leftUp.clamp(0, 5), rightUp.clamp(0, 5), highlightDown)),
      ),
    );
  }
}

class _HandsPainter extends CustomPainter {
  _HandsPainter(this.left, this.right, this.highlightDown);
  final int left;
  final int right;
  final bool highlightDown;

  // Finger geometry in a 100 x 112 box, thumb on the left (right hand shape).
  static const _xs = [13.0, 31.0, 49.0, 67.0, 85.0];
  static const _heights = [34.0, 50.0, 56.0, 50.0, 38.0];
  static const _base = 62.0;

  void _hand(Canvas canvas, int up) {
    final skin = Paint()..color = AppColors.skin;
    final down = Paint()..color = highlightDown ? AppColors.ten : AppColors.skinDown;
    for (var i = 0; i < 5; i++) {
      final x = _xs[i];
      if (i < up) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x - 8, _base - _heights[i], 16, _heights[i] + 12), const Radius.circular(8)),
          skin,
        );
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x - 8, _base - 8, 16, 18), const Radius.circular(8)),
          down,
        );
      }
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(2, 58, 96, 52), const Radius.circular(24)),
      skin,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 214;
    canvas.scale(s, s);
    canvas.save();
    // Left hand: mirrored so that its thumb points toward the middle.
    canvas.translate(102, 0);
    canvas.scale(-1, 1);
    _hand(canvas, left);
    canvas.restore();
    canvas.save();
    canvas.translate(112, 0);
    _hand(canvas, right);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HandsPainter old) =>
      old.left != left || old.right != right || old.highlightDown != highlightDown;
}
