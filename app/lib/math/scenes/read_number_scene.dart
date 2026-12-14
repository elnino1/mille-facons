import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/praise.dart';
import '../../shared/ui/app_theme.dart';
import '../base_ten.dart';
import '../number_words.dart';
import '../representations/base_ten_blocks.dart';
import '../texts_fr.dart';
import 'scene_base.dart';

/// Blocks are shown; the child picks the number among 3 (place confusions as
/// distractors). Then the table and the French word appear.
class ReadNumberScene extends StatelessWidget {
  const ReadNumberScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  /// Five numbers: two 2-digit ones (one in 70..99), then 3-digit ones, one of
  /// them with a zero (305-like). Digits are never all equal so that place
  /// swaps give real distractors.
  static List<int> plan(Random rng) {
    int pick(List<int> from) => from[rng.nextInt(from.length)];
    final twoDigit = [for (var n = 21; n <= 69; n++) if (n % 10 != 0 && n ~/ 10 != n % 10) n];
    final seventies = [for (var n = 71; n <= 98; n++) if (n % 10 != 0 && n ~/ 10 != n % 10) n];
    final threeDigit = [
      for (var n = 120; n <= 987; n++)
        if (!'$n'.contains('0') && {...'$n'.split('')}.length == 3) n,
    ];
    final withZero = [for (var n = 102; n <= 908; n++) if ((n ~/ 10) % 10 == 0 && n % 10 != 0 && n ~/ 100 != n % 10) n];
    final a = pick(threeDigit);
    var b = pick(threeDigit);
    while (b == a) {
      b = pick(threeDigit);
    }
    return [pick(twoDigit), pick(seventies), a, pick(withZero), b];
  }

  @override
  Widget build(BuildContext context) {
    final rng = random ?? Random();
    return QuizScene(
      controller: controller,
      rounds: [
        for (final n in plan(rng))
          () {
            final d = placeDigits(n);
            return QuizRound(
              answer: n,
              min: 10,
              max: 999,
              prompt: Fr.readCaption,
              spokenPrompt: Fr.readSpoken,
              fixedChoices: readChoices(n, rng),
              visual: (context, phase) => _ReadVisual(n: n, reveal: phase == QuizPhase.solved || phase == QuizPhase.hint),
              explanation: Fr.readExplanation(d.h, d.t, d.u),
              hintSpeech: Fr.readHint(d.h, d.t, d.u, n),
              strategy: PraiseStrategy.readNumber,
              solvedExtra: Fr.readSolved(n),
            );
          }(),
      ],
    );
  }
}

class _ReadVisual extends StatelessWidget {
  const _ReadVisual({required this.n, required this.reveal});
  final int n;
  final bool reveal;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 520,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 200,
            child: Align(alignment: Alignment.bottomCenter, child: BaseTenBlocks.number(n, key: const ValueKey('blocks'), cell: 6)),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 240,
            child: reveal
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PlaceValueTable.number(n, key: const ValueKey('table'), places: n >= 100 ? 3 : 2, digitSize: 44),
                      const SizedBox(height: 6),
                      Text(
                        frenchNumberWord(n),
                        key: const ValueKey('word'),
                        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w600, color: AppColors.ink),
                      ),
                    ],
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
