import 'package:material_ui/material_ui.dart';

import '../../shared/ui/app_theme.dart';

/// Whole on top, two parts below, proportional. When [partB] is null the second
/// part is the unknown: shown with a "?" unless [revealB] is true.
class PartWholeBar extends StatelessWidget {
  const PartWholeBar({
    super.key,
    required this.whole,
    required this.partA,
    this.partB,
    this.revealB = false,
    this.width = 420,
    this.height = 64,
    this.showCells = false,
  });

  final int whole;
  final int partA;
  final int? partB;
  final bool revealB;
  final double width;
  final double height;

  /// Also draw the [whole] unit cells under the parts: the known part filled,
  /// the other one outlined until [revealB] (like a ten-frame in one row).
  final bool showCells;

  static const colorA = Color(0xFF8BC3A3);
  static const colorB = AppColors.warm;

  @override
  Widget build(BuildContext context) {
    final b = partB ?? (whole - partA);
    final showB = partB != null || revealB;
    return Semantics(
      label: '$whole se partage en $partA et ${showB ? '$b' : 'un nombre à trouver'}',
      child: SizedBox(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _block('$whole', AppColors.accentSoft, AppColors.ink),
            const SizedBox(height: 8),
            Row(
              children: [
                if (partA > 0) Expanded(flex: partA, child: _block('$partA', colorA, Colors.white)),
                if (partA > 0 && b > 0) const SizedBox(width: 8),
                if (b > 0)
                  Expanded(
                    flex: b,
                    child: _block(showB ? '$b' : '?', showB ? colorB : colorB.withValues(alpha: 0.35),
                        showB ? Colors.white : AppColors.ink),
                  ),
              ],
            ),
            if (showCells) ...[
              const SizedBox(height: 12),
              Row(
                key: const ValueKey('unit-cells'),
                children: [
                  for (var i = 0; i < whole; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(child: _cell(i, showB)),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _cell(int i, bool showB) {
    final inA = i < partA;
    final filled = inA || showB;
    final color = inA ? colorA : colorB;
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        key: ValueKey('cell-$i-${filled ? 'full' : 'empty'}'),
        decoration: BoxDecoration(
          color: filled ? color : color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color, width: filled ? 0 : 2.5),
        ),
      ),
    );
  }

  Widget _block(String text, Color bg, Color fg) => Container(
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
        child: Text(text, style: TextStyle(fontSize: height * 0.55, fontWeight: FontWeight.w700, color: fg)),
      );
}
