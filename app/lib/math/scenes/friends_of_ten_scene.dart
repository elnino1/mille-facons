import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/praise.dart';
import '../../shared/ui/app_theme.dart';
import '../../shared/ui/equation.dart';
import '../../shared/ui/widgets.dart';
import '../number_words.dart';
import '../texts_fr.dart';
import '../representations/part_whole_bar.dart';
import '../representations/ten_frame.dart';
import 'scene_base.dart';
import 'scene_layout.dart';

/// Part-whole bar of 10 split k / (10 - k); the child picks the missing part.
/// At the end all pairs 1+9 ... 9+1 are shown.
class FriendsOfTenScene extends StatelessWidget {
  const FriendsOfTenScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  /// Known part per round; 5 + 5 first.
  static List<int> plan(Random rng) => [5, ...([1, 2, 3, 4, 6, 7, 8, 9]..shuffle(rng)).take(3)];

  @override
  Widget build(BuildContext context) {
    final plan = FriendsOfTenScene.plan(random ?? Random());
    return QuizScene(
      controller: controller,
      rounds: [
        for (final k in plan)
          QuizRound(
            answer: 10 - k,
            min: 1,
            max: 9,
            prompt: Fr.friendsCaption,
            spokenPrompt: Fr.friendsSpoken,
            visual: (context, phase) => _BarVisual(k: k, phase: phase),
            question: (context, phase) => Equation(
              [k, '+', (phase == QuizPhase.hint || phase == QuizPhase.solved) ? 10 - k : null, '=', 10],
              key: const ValueKey('equation'),
            ),
            explanation: Fr.friendsExplanation(k),
            hintSpeech: Fr.friendsHint(k),
            strategy: PraiseStrategy.complement,
            praiseArgs: {'a': spokenNumber(k), 'b': spokenNumber(10 - k)},
            solvedExtra: Fr.friendsSolved(k),
          ),
      ],
      finalPage: (context, finish) => _AllPairs(controller: controller, onDone: finish),
    );
  }
}

class _BarVisual extends StatelessWidget {
  const _BarVisual({required this.k, required this.phase});
  final int k;
  final QuizPhase phase;

  @override
  Widget build(BuildContext context) {
    final reveal = phase == QuizPhase.hint || phase == QuizPhase.solved;
    final showFrame = phase != QuizPhase.asking;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PartWholeBar(whole: 10, partA: k, revealB: reveal, width: 480),
        const SizedBox(height: 24),
        SizedBox(
          height: 150,
          child: showFrame
              ? TenFrame(
                  filled: {for (var i = 0; i < k; i++) i},
                  accent: {for (var i = k; i < 10; i++) i},
                  width: 300,
                )
              : null,
        ),
      ],
    );
  }
}

class _AllPairs extends StatefulWidget {
  const _AllPairs({required this.controller, required this.onDone});
  final SceneController controller;
  final VoidCallback onDone;

  @override
  State<_AllPairs> createState() => _AllPairsState();
}

class _AllPairsState extends State<_AllPairs> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.controller.say(Fr.friendsAllSpoken(), caption: Fr.friendsAllCaption);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SceneLayout(
      visual: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var a = 1; a <= 9; a++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 190,
                    child: Align(alignment: Alignment.centerLeft, child: Equation([a, '+', 10 - a], size: 32)),
                  ),
                  SizedBox(
                    width: 360,
                    child: Row(
                      children: [
                        Expanded(flex: a, child: _seg(AppColors.unit.withValues(alpha: 0.8))),
                        const SizedBox(width: 6),
                        Expanded(flex: 10 - a, child: _seg(AppColors.warm)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      action: Padding(
        padding: const EdgeInsets.all(16),
        child: BigButton(
          key: const ValueKey('done'),
          onPressed: widget.onDone,
          icon: Icons.check,
          color: AppColors.unit,
          semanticLabel: Fr.done,
          minSize: 88,
        ),
      ),
    );
  }

  Widget _seg(Color c) => Container(
        height: 30,
        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(10)),
      );
}
