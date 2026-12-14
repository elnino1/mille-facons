import 'package:material_ui/material_ui.dart';

import '../../shared/ui/app_theme.dart';
import '../../shared/ui/equation.dart';
import '../representations/base_ten_blocks.dart';

/// One line of "same calculation, other unit": a blocks + b blocks = result.
class UnitRowSpec {
  const UnitRowSpec({
    required this.kind,
    required this.a,
    required this.b,
    this.showResult = true,
    this.active = false,
    this.counted = false,
  });

  final BlockKind kind;
  final int a;
  final int b;

  /// Show the answer (otherwise the violet "?").
  final bool showResult;

  /// The line the child is answering (outlined).
  final bool active;

  /// Number the blocks 1, 2, 3... (hint: counting the rods aloud).
  final bool counted;
}

/// Lines of blocks with their equation, one under the other. The cell size
/// shrinks with the block so that all lines have about the same height.
class UnitRows extends StatelessWidget {
  const UnitRows({super.key, required this.rows});
  final List<UnitRowSpec> rows;

  static double cellFor(BlockKind kind) => switch (kind) {
        BlockKind.unit => 16,
        BlockKind.ten => 7,
        BlockKind.hundred => 5.5,
        BlockKind.thousand => 3,
      };

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < rows.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: _Row(key: ValueKey('unit-row-$i'), spec: rows[i]),
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({super.key, required this.spec});
  final UnitRowSpec spec;

  Widget _group(int from, int count) {
    final cell = UnitRows.cellFor(spec.kind);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < count; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (spec.counted)
                  Text('${from + i + 1}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.question)),
                BlockView(spec.kind, cell: cell, tapPadding: 0),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = spec.kind.value;
    final chip = spec.kind.color.withValues(alpha: 0.22);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: spec.active ? AppColors.accent : Colors.transparent, width: 3),
        color: spec.active ? Colors.white : Colors.transparent,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 300,
            height: spec.kind == BlockKind.unit ? 40 : 92,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _group(0, spec.a),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text('+', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600, color: AppColors.inkSoft)),
                    ),
                    _group(spec.a, spec.b),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 260,
            child: Equation(
              [
                EqNum(spec.a * m, chip: chip),
                '+',
                EqNum(spec.b * m, chip: chip),
                '=',
                spec.showResult ? (spec.a + spec.b) * m : null,
              ],
              size: 30,
            ),
          ),
        ],
      ),
    );
  }
}
