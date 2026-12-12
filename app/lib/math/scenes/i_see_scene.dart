import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/praise.dart';
import '../../shared/ui/app_theme.dart';
import '../../shared/ui/equation.dart';
import '../../shared/ui/widgets.dart';
import '../decomposition.dart';
import '../number_words.dart';
import '../texts_fr.dart';
import '../representations/dice_pattern.dart';
import '../representations/ten_frame.dart';
import 'scene_base.dart';

/// How long a pattern stays visible before being covered.
const seeDuration = Duration(seconds: 2);

/// "Je vois": a pattern is shown briefly then covered; "revoir" always replays.
class ISeeScene extends StatelessWidget {
  const ISeeScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  /// Two values up to 6 (the first one easy), two structured 7-10 and two
  /// "10 et n" values 11-20.
  static List<int> planValues(Random rng) {
    final easy = [2, 3]..shuffle(rng);
    final mid = [4, 5, 6]..shuffle(rng);
    final high = [7, 8, 9, 10]..shuffle(rng);
    final teens = [for (var v = 11; v <= 20; v++) v]..shuffle(rng);
    return [easy.first, mid.first, high[0], high[1], teens[0], teens[1]];
  }

  @override
  Widget build(BuildContext context) {
    final values = planValues(random ?? Random());
    return QuizScene(
      controller: controller,
      rounds: [
        for (final v in values)
          QuizRound(
            answer: v,
            min: v > 10 ? 11 : 1,
            max: v > 10 ? 20 : 10,
            prompt: Fr.seeCaption,
            spokenPrompt: Fr.seeSpoken,
            visual: (context, phase) => _SeeVisual(value: v, phase: phase),
            question: (context, phase) {
              if (phase == QuizPhase.asking) return null;
              final (a, b) = decompose(v);
              return Equation(b == 0 ? [v] : [v, '=', a, 'et', b], key: const ValueKey('equation'));
            },
            explanation: Fr.seeExplanation(v),
            hintSpeech: Fr.seeHint(v),
            strategy: PraiseStrategy.seen,
            praiseArgs: {'n': spokenNumber(v)},
            solvedExtra: '${decompositionSpoken(v)}.',
          ),
      ],
    );
  }
}

class _SeeVisual extends StatefulWidget {
  const _SeeVisual({required this.value, required this.phase});
  final int value;
  final QuizPhase phase;

  @override
  State<_SeeVisual> createState() => _SeeVisualState();
}

class _SeeVisualState extends State<_SeeVisual> {
  bool _visible = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _show();
  }

  void _show() {
    _timer?.cancel();
    setState(() => _visible = true);
    _timer = Timer(seeDuration, () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final explained = widget.phase != QuizPhase.asking;
    final revealed = explained || _visible;
    final v = widget.value;
    final (a, _) = decompose(v);
    final teen = v > 10;
    final w = teen ? 260.0 : (v > 6 ? 150 * 2 + 18.0 : 150.0);
    final h = teen ? DoubleTenFrame.heightFor(260) : 150.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        revealed
            ? (teen
                ? DoubleTenFrame(value: v, width: 260)
                : DicePattern(
                value: v,
                size: 150,
                color: AppColors.unit,
                secondColor: explained ? AppColors.warm : null,
                splitAt: explained ? a : null,
              ))
            : Container(
                key: const ValueKey('cover'),
                width: w,
                height: h,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.questionSoft,
                  borderRadius: BorderRadius.circular(27),
                ),
                child: const Text('?',
                    style: TextStyle(fontSize: 72, fontWeight: FontWeight.w800, color: AppColors.question)),
              ),
        const SizedBox(height: 16),
        SizedBox(
          height: 72,
          child: explained
              ? null
              : BigButton(
                  key: const ValueKey('replay'),
                  onPressed: _show,
                  icon: Icons.visibility_outlined,
                  label: Fr.seeAgain,
                  color: AppColors.accentSoft,
                  foreground: AppColors.ink,
                ),
        ),
      ],
    );
  }
}
