import 'package:material_ui/material_ui.dart';

import '../../shared/ui/app_theme.dart';

/// Dot positions (column, row) on a 3 x 3 grid. The order matters: the first
/// dots form the first group of the natural decomposition (see decompose()).
const _faces = <int, List<(int, int)>>{
  1: [(1, 1)],
  2: [(0, 0), (2, 2)],
  3: [(0, 0), (2, 2), (1, 1)],
  4: [(0, 0), (0, 2), (2, 0), (2, 2)],
  5: [(0, 0), (1, 1), (2, 2), (2, 0), (0, 2)],
  6: [(0, 0), (0, 1), (0, 2), (2, 0), (2, 1), (2, 2)],
};

/// Dice-like pattern of [value] (0..10). 1-6 is one classic face; 7-10 is a
/// structured 5 + (value - 5) with two faces side by side.
/// When [splitAt] is given, the first [splitAt] dots use [color] and the rest
/// use [secondColor] (decomposition view).
class DicePattern extends StatelessWidget {
  const DicePattern({
    super.key,
    required this.value,
    this.size = 140,
    this.color = AppColors.unit,
    this.secondColor,
    this.splitAt,
  });

  final int value;
  final double size;
  final Color color;
  final Color? secondColor;
  final int? splitAt;

  @override
  Widget build(BuildContext context) {
    final two = value > 6;
    return Semantics(
      label: 'Constellation de $value',
      child: SizedBox(
        width: two ? size * 2 + size * 0.12 : size,
        height: size,
        child: CustomPaint(
          painter: _DicePainter(value, color, secondColor ?? color, splitAt),
        ),
      ),
    );
  }
}

class _DicePainter extends CustomPainter {
  _DicePainter(this.value, this.color, this.second, this.splitAt);
  final int value;
  final Color color;
  final Color second;
  final int? splitAt;

  void _face(Canvas canvas, Rect rect, int n, int offset) {
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(rect.width * 0.18));
    canvas.drawRRect(rrect, Paint()..color = Colors.white);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = AppColors.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    final dots = _faces[n] ?? const [];
    final pad = rect.width * 0.2;
    final step = (rect.width - 2 * pad) / 2;
    final radius = rect.width * 0.09;
    for (var i = 0; i < dots.length; i++) {
      final (c, r) = dots[i];
      final inFirst = splitAt == null || (offset + i) < splitAt!;
      canvas.drawCircle(
        Offset(rect.left + pad + c * step, rect.top + pad + r * step),
        radius,
        Paint()..color = inFirst ? color : second,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (value <= 6) {
      _face(canvas, Offset.zero & size, value, 0);
    } else {
      final w = (size.width - size.height * 0.12) / 2;
      _face(canvas, Rect.fromLTWH(0, 0, w, size.height), 5, 0);
      _face(canvas, Rect.fromLTWH(w + size.height * 0.12, 0, w, size.height), value - 5, 5);
    }
  }

  @override
  bool shouldRepaint(_DicePainter old) =>
      old.value != value || old.color != color || old.second != second || old.splitAt != splitAt;
}
