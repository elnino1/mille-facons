import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/praise.dart';
import '../../shared/ui/app_theme.dart';
import '../number_words.dart';
import '../representations/hands_view.dart';
import 'scene_base.dart';

/// Fingers up = k; the child picks how many fingers are down (10 - k).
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
            prompt: 'Combien de doigts baissés ?',
            spokenPrompt: 'Il y a ${spokenNumber(k)} doigts levés. Combien de doigts sont baissés ?',
            visual: (context, phase) => _HandsVisual(k: k, phase: phase),
            explanation:
                'Il y a ${spokenNumber(k)} doigts levés. Les doigts baissés sont repliés, en bleu : il y en a ${spokenNumber(10 - k)}.',
            hintSpeech:
                'Regarde les doigts repliés, en bleu : ce sont les doigts baissés. Il y en a ${spokenNumber(10 - k)}. '
                '${spokenNumber(k)} et ${spokenNumber(10 - k)} font dix.',
            strategy: PraiseStrategy.complement,
            praiseArgs: {'a': spokenNumber(k), 'b': spokenNumber(10 - k)},
            solvedExtra: '${spokenNumber(k)} et ${spokenNumber(10 - k)} font dix.',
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        HandsView.value(k, width: 460, highlightDown: show),
        const SizedBox(height: 16),
        SizedBox(
          height: 60,
          child: (phase == QuizPhase.hint || phase == QuizPhase.solved)
              ? Text('$k + ${10 - k} = 10',
                  style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w600, color: AppColors.ink))
              : null,
        ),
      ],
    );
  }
}
