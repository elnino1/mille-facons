import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/praise.dart';
import '../representations/base_ten_blocks.dart';
import '../texts_fr.dart';
import 'scene_base.dart';
import 'unit_rows.dart';

/// 3 + 7 = 10 with cubes (solved), then 30 + 70 = ? with rods (100 / 10 / 37),
/// then one more pair.
class HundredScene extends StatelessWidget {
  const HundredScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  /// First addend: 3 (so 3 + 7), then one other pair.
  static List<int> plan(Random rng) => [3, ([1, 2, 4, 6, 7, 8, 9]..shuffle(rng)).first];

  @override
  Widget build(BuildContext context) {
    final rng = random ?? Random();
    return QuizScene(
      controller: controller,
      rounds: [
        for (final a in plan(rng))
          QuizRound(
            answer: 100,
            min: 1,
            max: 1000,
            prompt: Fr.hundredCaption,
            spokenPrompt: Fr.hundredSpoken(a),
            fixedChoices: ([100, 10, a * 10 + (10 - a)]..shuffle(rng)),
            visual: (context, phase) => UnitRows(rows: [
              UnitRowSpec(kind: BlockKind.unit, a: a, b: 10 - a),
              UnitRowSpec(
                kind: BlockKind.ten,
                a: a,
                b: 10 - a,
                active: true,
                showResult: phase == QuizPhase.solved || phase == QuizPhase.hint,
                counted: phase == QuizPhase.hint,
              ),
            ]),
            explanation: Fr.hundredExplanation(a),
            hintSpeech: Fr.hundredHint(a),
            strategy: PraiseStrategy.hundred,
            solvedExtra: Fr.hundredSolved(a),
          ),
      ],
    );
  }
}
