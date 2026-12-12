import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/praise.dart';
import '../../shared/ui/app_theme.dart';
import '../../shared/ui/widgets.dart';
import '../number_words.dart';
import '../representations/part_whole_bar.dart';
import '../representations/ten_frame.dart';
import 'scene_base.dart';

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
            prompt: '$k et ? font 10',
            spokenPrompt: '${spokenNumber(k)} et combien font dix ?',
            visual: (context, phase) => _BarVisual(k: k, phase: phase),
            explanation:
                'Dix, c\'est ${spokenNumber(k)} et ${spokenNumber(10 - k)}. Les cases orange complètent le cadre.',
            hintSpeech:
                'Regarde le cadre : ${spokenNumber(k)} cases sont pleines. Il en manque ${spokenNumber(10 - k)}. '
                '${spokenNumber(k)} et ${spokenNumber(10 - k)} font dix.',
            strategy: PraiseStrategy.complement,
            praiseArgs: {'a': spokenNumber(k), 'b': spokenNumber(10 - k)},
            solvedExtra: '${spokenNumber(k)} et ${spokenNumber(10 - k)} font dix.',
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
      final pairs = [for (var a = 1; a <= 9; a++) '${spokenNumber(a)} et ${spokenNumber(10 - a)}'];
      widget.controller.say('Voici tous les amis de dix. ${pairs.join(', ')}. Ensemble, ils font toujours dix.');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var a = 1; a <= 9; a++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 150,
                            child: Text('$a + ${10 - a}',
                                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w600, color: AppColors.ink)),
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
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: BigButton(
            key: const ValueKey('done'),
            onPressed: widget.onDone,
            icon: Icons.check,
            color: AppColors.unit,
            semanticLabel: 'Terminé',
            minSize: 88,
          ),
        ),
      ],
    );
  }

  Widget _seg(Color c) => Container(
        height: 30,
        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(10)),
      );
}
