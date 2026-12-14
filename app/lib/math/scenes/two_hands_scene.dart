import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/praise.dart';
import '../../shared/ui/equation.dart';
import '../number_words.dart';
import '../texts_fr.dart';
import '../representations/hands_view.dart';
import 'scene_base.dart';

/// Fingers up = k; the child picks how many fingers are missing to make 10.
/// The hint shows the missing fingers as faint ghosts and counts them aloud.
class TwoHandsScene extends StatelessWidget {
  const TwoHandsScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  /// Fingers up per round; the first round is easy (5 or 9 up).
  static List<int> plan(Random rng) {
    final firstOptions = [9, 5]..shuffle(rng);
    final rest = [for (var k = 1; k <= 9; k++) if (k != firstOptions.first) k]..shuffle(rng);
    return [firstOptions.first, ...rest.take(4)];
  }

  @override
  Widget build(BuildContext context) {
    final plan = TwoHandsScene.plan(random ?? Random());
    return QuizScene(
      controller: controller,
      rounds: [
        for (final k in plan)
          QuizRound(
            answer: 10 - k,
            min: 1,
            max: 9,
            prompt: Fr.handsCaption,
            spokenPrompt: Fr.handsSpoken(k),
            visual: (context, phase) => _HandsVisual(k: k, phase: phase),
            question: (context, phase) {
              final known = phase == QuizPhase.hint || phase == QuizPhase.solved;
              return Equation([k, '+', known ? 10 - k : null, '=', 10], key: const ValueKey('equation'));
            },
            explanation: Fr.handsExplanation(k),
            hintSpeech: Fr.handsHint(k),
            hintCounting: [for (var i = 1; i <= 10 - k; i++) spokenNumber(i)],
            strategy: PraiseStrategy.complement,
            praiseArgs: {'a': spokenNumber(k), 'b': spokenNumber(10 - k)},
            solvedExtra: Fr.friendsSolved(k),
          ),
      ],
    );
  }
}

class _HandsVisual extends StatelessWidget {
  const _HandsVisual({required this.k, required this.phase});
  final int k;
  final QuizPhase phase;

  @override
  Widget build(BuildContext context) {
    final show = phase != QuizPhase.asking;
    return HandsView.value(k, width: 540, ghostMissing: show);
  }
}
