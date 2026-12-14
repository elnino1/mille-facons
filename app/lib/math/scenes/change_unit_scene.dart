import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/praise.dart';
import '../representations/base_ten_blocks.dart';
import '../texts_fr.dart';
import 'scene_base.dart';
import 'unit_rows.dart';

/// Same calculation with cubes, rods and flats side by side:
/// 1 + 1 = 2, then 10 + 10 and 100 + 100; then 3 + 4, 30 + 40, 300 + 400.
class ChangeUnitScene extends StatelessWidget {
  const ChangeUnitScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  /// (a, b) per round: 1 + 1 first, then a second pair (3 + 4 by default).
  static const pairs = [(1, 1), (3, 4)];

  /// The three choices of a line: the answer, the answer in another unit and
  /// a typical confusion.
  static List<int> choicesFor(int a, int b, int line, Random rng) {
    final sum = a + b;
    final m = line == 0 ? 10 : 100;
    // Line 1 (rods) reads 2 / 20 / 11; line 2 (flats) reads 20 / 200 / 2000.
    final result = line == 0 ? [sum * m, sum, a == b ? 11 : a * 10 + b] : [sum * m, sum * 10, sum * 1000];
    return result.toSet().toList()..shuffle(rng);
  }

  @override
  Widget build(BuildContext context) {
    final rng = random ?? Random();
    return QuizScene(
      controller: controller,
      rounds: [
        for (final (a, b) in pairs)
          for (final line in [0, 1])
            QuizRound(
              answer: (a + b) * (line == 0 ? 10 : 100),
              min: 1,
              max: 1000000,
              prompt: Fr.changeUnitCaption(line),
              spokenPrompt: Fr.changeUnitIntro(a, b, line),
              fixedChoices: choicesFor(a, b, line, rng),
              visual: (context, phase) => UnitRows(rows: [
                UnitRowSpec(kind: BlockKind.unit, a: a, b: b),
                UnitRowSpec(
                  kind: BlockKind.ten,
                  a: a,
                  b: b,
                  active: line == 0,
                  showResult: line == 1 || phase == QuizPhase.solved || (line == 0 && phase == QuizPhase.hint),
                  counted: line == 0 && phase == QuizPhase.hint,
                ),
                UnitRowSpec(
                  kind: BlockKind.hundred,
                  a: a,
                  b: b,
                  active: line == 1,
                  showResult: line == 1 && (phase == QuizPhase.solved || phase == QuizPhase.hint),
                  counted: line == 1 && phase == QuizPhase.hint,
                ),
              ]),
              explanation: Fr.changeUnitExplanation(a, b, line),
              hintSpeech: Fr.changeUnitHint(a, b, line),
              strategy: PraiseStrategy.sameCalc,
              solvedExtra: Fr.changeUnitSolved(a, b, line),
            ),
      ],
    );
  }
}
