import 'package:material_ui/material_ui.dart';

import '../../shared/ui/app_theme.dart';
import '../base_ten.dart';
import 'digit_word.dart';

/// The four base-ten blocks. Montessori colors: units green (small cube),
/// tens blue (rod of 10 segments), hundreds red (flat of 10 x 10), thousands
/// green again (big cube) — told apart by its size and its grid.
enum BlockKind {
  unit(1, 'unité', 'cube', Color(0xFF6DBB8A)),
  ten(10, 'dizaine', 'barre', Color(0xFF6BA3D6)),
  hundred(100, 'centaine', 'plaque', Color(0xFFE28B86)),
  thousand(1000, 'millier', 'gros cube', Color(0xFF6DBB8A));

  const BlockKind(this.value, this.word, this.shape, this.color);
  final int value;

  /// Math word (always shown with the block and the everyday word).
  final String word;

  /// Shape name.
  final String shape;
  final Color color;

  /// Front face size, in cells.
  (double, double) get face => switch (this) {
        unit => (1, 1),
        ten => (1, 10),
        hundred => (10, 10),
        thousand => (10, 10),
      };

  /// Depth, in cells (the flat is thin, the big cube is deep).
  double get depth => this == thousand ? 3.5 : 0.35;

  /// Total width and height in cells, depth included.
  (double, double) get extent => (face.$1 + depth, face.$2 + depth);

  /// Block of place 0..3.
  static BlockKind ofPlace(int place) => values[place.clamp(0, 3)];
}

Color _shade(Color c, double amount) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
}

/// Lighter, less saturated version of a block color (a counted block).
Color _countedTint(Color c) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withSaturation(hsl.saturation * 0.6).withLightness((hsl.lightness + 0.2).clamp(0.0, 0.92)).toColor();
}

/// Draws one block (flat 2.5D: front, top and right faces) in [size].
/// [cell] is the size of a unit cube's front face, in pixels.
class BlockPainter extends CustomPainter {
  const BlockPainter(this.kind, this.cell, {this.highlight = false, this.dimmed = false, this.counted = false});

  final BlockKind kind;
  final double cell;
  final bool highlight;
  final bool dimmed;

  /// The child has counted this block: paler and desaturated, with a check.
  final bool counted;

  @override
  void paint(Canvas canvas, Size size) {
    final (fw, fh) = kind.face;
    final w = fw * cell;
    final h = fh * cell;
    final d = kind.depth * cell;
    final base = dimmed
        ? kind.color.withValues(alpha: 0.35)
        : (counted ? _countedTint(kind.color) : kind.color);
    final top = _shade(base, 0.12);
    final side = _shade(base, -0.14);
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (cell * 0.06).clamp(0.6, 1.6);
    final edge = Paint()
      ..color = _shade(base, -0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (cell * 0.05).clamp(0.6, 1.4)
      ..strokeJoin = StrokeJoin.round;

    // Offsets: the front face sits at the bottom left, depth goes up and right.
    final front = Rect.fromLTWH(0, d, w, h);
    final topFace = Path()
      ..moveTo(0, d)
      ..lineTo(d, 0)
      ..lineTo(w + d, 0)
      ..lineTo(w, d)
      ..close();
    final rightFace = Path()
      ..moveTo(w, d)
      ..lineTo(w + d, 0)
      ..lineTo(w + d, h)
      ..lineTo(w, h + d)
      ..close();
    canvas.drawPath(topFace, Paint()..color = top);
    canvas.drawPath(rightFace, Paint()..color = side);
    canvas.drawRect(front, Paint()..color = base);

    // Grid on the front face: one line per cell.
    if (kind != BlockKind.unit) {
      for (var i = 1; i < fw; i++) {
        canvas.drawLine(Offset(i * cell, d), Offset(i * cell, d + h), line);
      }
      for (var j = 1; j < fh; j++) {
        canvas.drawLine(Offset(0, d + j * cell), Offset(w, d + j * cell), line);
      }
    }
    if (kind == BlockKind.thousand) {
      // Grid on the top and right faces too, so it reads as a big cube.
      for (var i = 1; i < 10; i++) {
        final x = i * cell;
        canvas.drawLine(Offset(x, d), Offset(x + d, 0), line);
        final y = i * cell;
        canvas.drawLine(Offset(w, d + y), Offset(w + d, y), line);
      }
    }
    canvas.drawRect(front, edge);
    canvas.drawPath(topFace, edge);
    canvas.drawPath(rightFace, edge);
    if (counted) _paintCheck(canvas, front);
    if (highlight) {
      canvas.drawRect(
        front.inflate(2).shift(Offset.zero),
        Paint()
          ..color = AppColors.warm
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
  }

  /// A small white badge with a green check at the top of the front face.
  void _paintCheck(Canvas canvas, Rect front) {
    final r = (cell * 0.42).clamp(5.0, 11.0);
    // Flats are stacked with an offset: keep the badge in the visible bottom-left corner.
    final c = switch (kind) {
      BlockKind.unit => front.center,
      BlockKind.hundred || BlockKind.thousand => Offset(front.left + r + 2, front.bottom - r - 2),
      BlockKind.ten => Offset(front.center.dx, front.top + r + cell * 0.35),
    };
    canvas.drawCircle(c, r, Paint()..color = Colors.white);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = const Color(0xFF3F8F62)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    final tick = Path()
      ..moveTo(c.dx - r * 0.45, c.dy + r * 0.02)
      ..lineTo(c.dx - r * 0.1, c.dy + r * 0.38)
      ..lineTo(c.dx + r * 0.5, c.dy - r * 0.34);
    canvas.drawPath(
      tick,
      Paint()
        ..color = const Color(0xFF3F8F62)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (r * 0.28).clamp(1.4, 2.6)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(BlockPainter old) =>
      old.kind != kind ||
      old.cell != cell ||
      old.highlight != highlight ||
      old.dimmed != dimmed ||
      old.counted != counted;
}

/// One block as a widget, optionally tappable. A tappable block gets a
/// transparent margin of [tapPadding] so that the target stays comfortable.
class BlockView extends StatelessWidget {
  const BlockView(
    this.kind, {
    super.key,
    this.cell = 20,
    this.onTap,
    this.highlight = false,
    this.dimmed = false,
    this.counted = false,
    this.tapPadding = 6,
    this.semanticLabel,
  });

  final BlockKind kind;
  final double cell;
  final VoidCallback? onTap;
  final bool highlight;
  final bool dimmed;
  final bool counted;
  final double tapPadding;
  final String? semanticLabel;

  /// Size of the drawing alone.
  Size get drawSize => Size(kind.extent.$1 * cell, kind.extent.$2 * cell);

  @override
  Widget build(BuildContext context) {
    final paint = SizedBox(
      width: drawSize.width,
      height: drawSize.height,
      child: CustomPaint(painter: BlockPainter(kind, cell, highlight: highlight, dimmed: dimmed, counted: counted)),
    );
    final label = semanticLabel ?? kind.shape;
    if (onTap == null) {
      return Semantics(label: label, child: paint);
    }
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(padding: EdgeInsets.all(tapPadding), child: paint),
      ),
    );
  }
}

/// A block drawn to fit a square of [size] (table headers, buttons).
class BlockIcon extends StatelessWidget {
  const BlockIcon(this.kind, {super.key, this.size = 32});
  final BlockKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (w, h) = kind.extent;
    final cell = size / (w > h ? w : h);
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: Center(child: BlockView(kind, cell: cell)),
      ),
    );
  }
}

/// A number shown as blocks grouped by place: flats, rods, cubes (and big
/// cubes for thousands). Each group wraps on its own so that the whole fits in
/// a modest width.
class BaseTenBlocks extends StatelessWidget {
  const BaseTenBlocks({
    super.key,
    this.thousands = 0,
    required this.hundreds,
    required this.tens,
    required this.units,
    this.cell = 8,
    this.gap = 18,
  });

  /// Blocks for [value] (0..9999).
  factory BaseTenBlocks.number(int value, {Key? key, double cell = 8}) => BaseTenBlocks(
        key: key,
        thousands: value ~/ 1000,
        hundreds: (value ~/ 100) % 10,
        tens: (value ~/ 10) % 10,
        units: value % 10,
        cell: cell,
      );

  final int thousands;
  final int hundreds;
  final int tens;
  final int units;

  /// Pixels per unit cube.
  final double cell;
  final double gap;

  int get value => thousands * 1000 + placeValueOf(hundreds, tens, units);

  Widget _group(BlockKind kind, int count, int perRow, double c) {
    if (count == 0) return const SizedBox.shrink();
    final (w, _) = kind.extent;
    final slot = w * c + 4;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: slot * perRow + 2),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [for (var i = 0; i < count; i++) BlockView(kind, cell: c, tapPadding: 0)],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = <Widget>[
      _group(BlockKind.thousand, thousands, 2, cell * 0.6),
      _group(BlockKind.hundred, hundreds, 3, cell),
      _group(BlockKind.ten, tens, 10, cell * 1.4),
      _group(BlockKind.unit, units, 5, cell * 2.2),
    ].where((w) => w is! SizedBox).toList();
    return Semantics(
      label: '$thousands milliers, $hundreds centaines, $tens dizaines, $units unités',
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: gap,
        runSpacing: gap,
        children: groups.isEmpty ? [SizedBox(height: cell * 3)] : groups,
      ),
    );
  }
}

/// Place-value table: one column per place (thousands optional), a header with
/// the block icon and the word, then the digit colored by place with its shape
/// mark (this topic only). Leading zeros are faded.
class PlaceValueTable extends StatelessWidget {
  const PlaceValueTable({
    super.key,
    required this.hundreds,
    required this.tens,
    required this.units,
    this.thousands = 0,
    this.places = 3,
    this.digitSize = 54,
    this.hideHundreds = false,
  });

  factory PlaceValueTable.number(int value, {Key? key, int places = 3, double digitSize = 54}) =>
      PlaceValueTable(
        key: key,
        thousands: value ~/ 1000,
        hundreds: (value ~/ 100) % 10,
        tens: (value ~/ 10) % 10,
        units: value % 10,
        places: places,
        digitSize: digitSize,
      );

  final int thousands;
  final int hundreds;
  final int tens;
  final int units;

  /// 2 (dizaines | unités), 3 (+ centaines) or 4 (+ milliers).
  final int places;
  final double digitSize;
  final bool hideHundreds;

  static const _words = ['unités', 'dizaines', 'centaines', 'milliers'];

  int get value => thousands * 1000 + placeValueOf(hundreds, tens, units);

  @override
  Widget build(BuildContext context) {
    final digits = [units, tens, hundreds, thousands];
    final shown = places.clamp(2, 4);
    return Semantics(
      label: 'Tableau : $hundreds centaines, $tens dizaines, $units unités',
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line, width: 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var p = shown - 1; p >= 0; p--) ...[
              if (p < shown - 1) Container(width: 2, height: digitSize * 2.1, color: AppColors.line),
              _column(p, digits[p], leadingZero: _isLeadingZero(p)),
            ],
          ],
        ),
      ),
    );
  }

  bool _isLeadingZero(int p) {
    for (var q = 3; q >= p; q--) {
      final d = [units, tens, hundreds, thousands][q];
      if (d != 0) return false;
    }
    return p != 0;
  }

  Widget _column(int place, int digit, {required bool leadingZero}) {
    final kind = BlockKind.ofPlace(place);
    return SizedBox(
      width: digitSize * 2.1,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            key: ValueKey('table-head-$place'),
            height: digitSize * 0.95,
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                BlockIcon(kind, size: digitSize * 0.55),
                const SizedBox(width: 4),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _words[place],
                      style: TextStyle(fontSize: digitSize * 0.3, fontWeight: FontWeight.w600, color: AppColors.inkSoft),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Opacity(
            key: ValueKey('table-digit-$place'),
            opacity: leadingZero ? 0.25 : 1,
            // A column can hold more than 9 while the child is still grouping
            // (12 loose cubes in the units column): then it is a plain count.
            child: digit > 9
                ? SizedBox(
                    height: digitSize * 1.05 + 36,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Text('$digit',
                          style: TextStyle(
                              fontSize: digitSize,
                              fontWeight: FontWeight.w700,
                              color: AppColors.placeValue(place),
                              height: 1.05)),
                    ),
                  )
                : DigitWord(
                    value: digit,
                    placeOffset: place,
                    digitSize: digitSize,
                    showWord: false,
                    showShapeMarks: true,
                  ),
          ),
        ],
      ),
    );
  }
}
