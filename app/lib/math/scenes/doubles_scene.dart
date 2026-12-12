import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/praise.dart';
import '../../shared/ui/app_theme.dart';
import '../number_words.dart';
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
            prompt: '$n et $n : combien en tout ?',
            spokenPrompt: '${spokenNumber(n)} et ${spokenNumber(n)}. Combien en tout ?',
            visual: (context, phase) => _DoubleVisual(n: n, phase: phase),
            explanation:
                'Il y a ${spokenNumber(n)} en haut et ${spokenNumber(n)} en bas. Ça fait ${spokenNumber(2 * n)}.',
            hintSpeech:
                '${spokenNumber(n)} d\'un côté, ${spokenNumber(n)} de l\'autre. Ensemble : ${spokenNumber(2 * n)}.',
            strategy: PraiseStrategy.doubles,
            praiseArgs: {'n': spokenNumber(n), 'total': spokenNumber(2 * n)},
          ),
      ],
    );
  }
}

class _DoubleVisual extends StatelessWidget {
  const _DoubleVisual({required this.n, required this.phase});
  final int n;
  final QuizPhase phase;

  @override
  Widget build(BuildContext context) {
    final known = phase == QuizPhase.hint || phase == QuizPhase.solved;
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
        const SizedBox(height: 16),
        Text(
          known ? '$n + $n = ${2 * n}' : '$n + $n = ?',
          key: const ValueKey('equation'),
          style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w600, color: AppColors.ink),
        ),
      ],
    );
  }
}
