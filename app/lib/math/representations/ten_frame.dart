import 'package:material_ui/material_ui.dart';

import '../../shared/ui/app_theme.dart';

/// 2 x 5 ten-frame. Cell index = row * 5 + column.
/// [filled] cells show a token, [accent] cells a token in the second color
/// (group or cells filled by the child), [labels] show a small number in
/// empty cells (hint). [onCellTap] makes the frame interactive.
class TenFrame extends StatelessWidget {
  const TenFrame({
    super.key,
    this.filled = const {},
    this.accent = const {},
    this.labels = const {},
    this.onCellTap,
    this.width = 380,
    this.color = AppColors.unit,
    this.accentColor = AppColors.warm,
  });

  /// Cells 0..value-1 filled, row by row.
  factory TenFrame.sequential(int value, {Key? key, double width = 380}) =>
      TenFrame(key: key, filled: {for (var i = 0; i < value.clamp(0, 10); i++) i}, width: width);

  final Set<int> filled;
  final Set<int> accent;
  final Map<int, String> labels;
  final ValueChanged<int>? onCellTap;
  final double width;
  final Color color;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final cell = width / 5;
    return Semantics(
      label: 'Cadre de dix, ${filled.length + accent.length} cases remplies',
      child: Container(
        width: width,
        height: cell * 2,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line, width: 2.5),
        ),
        child: Column(
          children: [
            for (var r = 0; r < 2; r++)
              Expanded(
                child: Row(
                  children: [
                    for (var c = 0; c < 5; c++) Expanded(child: _cell(r * 5 + c)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _cell(int i) {
    final isFilled = filled.contains(i);
    final isAccent = accent.contains(i);
    final label = labels[i];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onCellTap == null ? null : () => onCellTap!(i),
      child: Container(
        margin: const EdgeInsets.all(0.5),
        decoration: BoxDecoration(border: Border.all(color: AppColors.line.withValues(alpha: 0.6))),
        child: Center(
          child: FractionallySizedBox(
            widthFactor: 0.66,
            heightFactor: 0.66,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isFilled ? color : (isAccent ? accentColor : Colors.transparent),
              ),
              child: label == null
                  ? null
                  : Center(
                      child: Text(label, style: const TextStyle(fontSize: 22, color: AppColors.inkSoft)),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Numbers 11..20 as "10 et n": a full ten-frame (first color) above a second
/// ten-frame holding the n extra cells (second color).
class DoubleTenFrame extends StatelessWidget {
  const DoubleTenFrame({super.key, required this.value, this.width = 260});

  /// 10..20.
  final int value;
  final double width;

  static const gap = 14.0;

  /// Total height for a given frame [width].
  static double heightFor(double width) => (width / 5) * 4 + gap;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(10, 20);
    return Semantics(
      label: '$v, c\'est dix et ${v - 10}',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TenFrame(filled: {for (var i = 0; i < 10; i++) i}, width: width),
          const SizedBox(height: gap),
          TenFrame(accent: {for (var i = 0; i < v - 10; i++) i}, width: width),
        ],
      ),
    );
  }
}
