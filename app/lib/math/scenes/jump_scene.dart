import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../shared/praise.dart';
import '../../shared/rewards.dart';
import '../../shared/ui/equation.dart';
import '../../shared/ui/widgets.dart';
import '../number_words.dart';
import '../representations/number_line.dart';
import '../texts_fr.dart';
import 'scene_base.dart';

/// Number line 0..10, the monster stands on k: how big is the jump to 10?
class JumpScene extends StatelessWidget {
  const JumpScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  /// Start positions: 7 first (a jump of 3), then four others.
  static List<int> plan(Random rng) => [7, ...([1, 2, 3, 4, 5, 6, 8, 9]..shuffle(rng)).take(4)];

  @override
  Widget build(BuildContext context) {
    final rng = random ?? Random();
    return QuizScene(
      controller: controller,
      rounds: [
        for (final k in plan(rng))
          QuizRound(
            answer: 10 - k,
            min: 1,
            max: 9,
            prompt: Fr.jumpCaption,
            spokenPrompt: Fr.jumpSpoken(k),
            visual: (context, phase) => _JumpVisual(k: k, phase: phase),
            question: (context, phase) => Equation(
              [k, '+', (phase == QuizPhase.solved || phase == QuizPhase.hint) ? 10 - k : null, '=', 10],
              key: const ValueKey('equation'),
            ),
            explanation: Fr.jumpExplanation(k),
            hintSpeech: Fr.jumpHint,
            hintCounting: [...Fr.jumpHops(k), 'Ça fait ${spokenNumber(10 - k)} petits sauts.'],
            strategy: PraiseStrategy.jumped,
            praiseArgs: {'a': spokenNumber(k), 'b': spokenNumber(10 - k)},
            solvedExtra: Fr.jumpSolved(k),
          ),
      ],
    );
  }
}

class _JumpVisual extends StatelessWidget {
  const _JumpVisual({required this.k, required this.phase});
  final int k;
  final QuizPhase phase;

  @override
  Widget build(BuildContext context) {
    final monster = context.read<RewardsStore>().monster;
    final solved = phase == QuizPhase.solved;
    return TweenAnimationBuilder<double>(
      // The monster jumps once the answer is right (no animation when reduced).
      tween: Tween(end: solved ? 1 : 0),
      duration: motionDuration(context, 900),
      curve: Curves.easeInOut,
      builder: (context, t, _) => NumberLine(
        monster: monster,
        from: k,
        progress: t,
        showArc: solved,
        showHops: phase == QuizPhase.hint,
      ),
    );
  }
}
