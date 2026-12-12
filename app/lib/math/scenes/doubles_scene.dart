import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/praise.dart';
import '../../shared/ui/equation.dart';
import '../number_words.dart';
import '../texts_fr.dart';
import '../representations/hands_view.dart';
import '../representations/ten_frame.dart';
import 'scene_base.dart';

/// Doubles 1+1 ... 5+5 as mirrored patterns (two identical hands, two rows of
/// the ten-frame).
class DoublesScene extends StatelessWidget {
  const DoublesScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  /// 1 + 1 first, then the others in random order.
  static List<int> plan(Random rng) => [1, ...([2, 3, 4, 5]..shuffle(rng))];

  @override
  Widget build(BuildContext context) {
    final plan = DoublesScene.plan(random ?? Random());
    return QuizScene(
      controller: controller,
      rounds: [
        for (final n in plan)
          QuizRound(
            answer: 2 * n,
            min: 2,
            max: 10,
            prompt: Fr.doublesCaption,
            spokenPrompt: Fr.doublesSpoken,
            visual: (context, phase) => _DoubleVisual(n: n),
            question: (context, phase) {
              final known = phase == QuizPhase.hint || phase == QuizPhase.solved;
              return Equation([n, '+', n, '=', known ? 2 * n : null], key: const ValueKey('equation'));
            },
            explanation: Fr.doublesExplanation(n),
            hintSpeech: Fr.doublesHint(n),
            strategy: PraiseStrategy.doubles,
            praiseArgs: {'n': spokenNumber(n), 'total': spokenNumber(2 * n)},
          ),
      ],
    );
  }
}

class _DoubleVisual extends StatelessWidget {
  const _DoubleVisual({required this.n});
  final int n;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        HandsView(leftUp: n, rightUp: n, width: 400),
        const SizedBox(height: 20),
        TenFrame(
          filled: {for (var i = 0; i < n; i++) i},
          accent: {for (var i = 0; i < n; i++) 5 + i},
          width: 340,
        ),
      ],
    );
  }
}
