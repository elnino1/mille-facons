import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/audio_service.dart';
import '../../shared/praise.dart';
import '../../shared/ui/equation.dart';
import '../../shared/ui/app_theme.dart';
import '../base_ten.dart';
import '../number_words.dart';
import '../representations/base_ten_blocks.dart';
import '../representations/place_value_board.dart';
import '../texts_fr.dart';
import 'scene_base.dart';

/// Blocks are shown in columns Centaines / Dizaines / Unités. The child taps
/// each block to count it (it turns paler, the column counter goes up and the
/// voice counts), then picks the number among 3 (place confusions as
/// distractors).
///
/// Progressive fading keeps it from becoming trivial: in the first
/// [scaffoldedRounds] items the counters are visible and everything counted
/// says "2 centaines plus 3 dizaines plus 7 unités, ça fait 237"; afterwards
/// the counter boxes are hidden (blocks are still tappable and change tint,
/// but there is no number and no spoken total) and only « Je ne sais pas »
/// (or the answer) shows them.
class ReadNumberScene extends StatefulWidget {
  const ReadNumberScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  /// Items with visible counters (the others hide them).
  static const scaffoldedRounds = 2;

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
  State<ReadNumberScene> createState() => _ReadNumberSceneState();
}

/// Counting state of one item: which blocks were counted.
class _ReadRound extends ChangeNotifier {
  _ReadRound(this.n, {required this.scaffolded}) {
    final d = placeDigits(n);
    var id = 0;
    blocks = [
      for (var i = 0; i < d.h; i++) (id: id++, kind: BlockKind.hundred),
      for (var i = 0; i < d.t; i++) (id: id++, kind: BlockKind.ten),
      for (var i = 0; i < d.u; i++) (id: id++, kind: BlockKind.unit),
    ];
  }

  final int n;

  /// Counters visible from the start (the first items).
  final bool scaffolded;
  late final List<({int id, BlockKind kind})> blocks;
  final Set<int> counted = {};

  bool get allCounted => counted.length == blocks.length;

  int countedOf(BlockKind kind, {required bool everything}) =>
      blocks.where((b) => b.kind == kind && (everything || counted.contains(b.id))).length;

  void count(int id) {
    if (counted.add(id)) notifyListeners();
  }
}

class _ReadNumberSceneState extends State<ReadNumberScene> {
  late final List<_ReadRound> _rounds;
  late final List<QuizRound> _quiz;

  @override
  void initState() {
    super.initState();
    final rng = widget.random ?? Random();
    final plan = ReadNumberScene.plan(rng);
    _rounds = [
      for (var i = 0; i < plan.length; i++)
        _ReadRound(plan[i], scaffolded: i < ReadNumberScene.scaffoldedRounds),
    ];
    _quiz = [
      for (final r in _rounds)
        () {
          final d = placeDigits(r.n);
          return QuizRound(
            answer: r.n,
            min: 10,
            max: 999,
            prompt: Fr.readCaption,
            spokenPrompt: Fr.readSpoken,
            fixedChoices: readChoices(r.n, rng),
            visual: (context, phase) => _ReadVisual(
              round: r,
              controller: widget.controller,
              reveal: phase == QuizPhase.solved || phase == QuizPhase.hint,
            ),
            question: (context, phase) => ListenableBuilder(
              listenable: r,
              builder: (context, _) {
                final reveal = phase == QuizPhase.solved || phase == QuizPhase.hint;
                final show = reveal || (r.scaffolded && r.allCounted);
                return show ? _sumEquation(r.n) : const SizedBox.shrink();
              },
            ),
            explanation: Fr.readExplanation(d.h, d.t, d.u),
            hintSpeech: Fr.readHint(d.h, d.t, d.u, r.n),
            strategy: PraiseStrategy.readNumber,
            solvedExtra: Fr.readSolved(r.n),
          );
        }(),
    ];
  }

  @override
  void dispose() {
    for (final r in _rounds) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => QuizScene(controller: widget.controller, rounds: _quiz);
}

/// `200 + 30 + 7 = 237` with colored chips (zero places left out).
Widget _sumEquation(int n) {
  final d = placeDigits(n);
  final terms = <Object?>[];
  void add(int v, Color chip) {
    if (v == 0) return;
    if (terms.isNotEmpty) terms.add('+');
    terms.add(EqNum(v, chip: chip.withValues(alpha: 0.22)));
  }

  add(d.h * 100, AppColors.hundred);
  add(d.t * 10, AppColors.ten);
  add(d.u, AppColors.unit);
  terms
    ..add('=')
    ..add(n);
  return Equation(terms, key: const ValueKey('equation'), size: 44);
}

class _ReadVisual extends StatelessWidget {
  const _ReadVisual({required this.round, required this.controller, required this.reveal});
  final _ReadRound round;
  final SceneController controller;

  /// "Je ne sais pas" or the right answer: everything is counted and shown.
  final bool reveal;

  void _tap(BuildContext context, int id, BlockKind kind) {
    if (reveal || round.counted.contains(id)) return;
    round.count(id);
    controller.sfx(Sfx.tap);
    // The voice counts aloud only while the counters are visible.
    if (round.scaffolded) {
      final k = round.countedOf(kind, everything: false);
      controller.speak(
        switch (kind) {
          BlockKind.hundred => Fr.hundredsOf(k),
          BlockKind.ten => Fr.tensOf(k),
          _ => Fr.unitsOf(k),
        },
        interrupt: false,
      );
      if (round.allCounted) {
        final d = placeDigits(round.n);
        controller.speak(Fr.placeSumSpoken(d.h, d.t, d.u), interrupt: false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = round.n;
    return ListenableBuilder(
      listenable: round,
      builder: (context, _) {
        final showCounters = round.scaffolded || reveal;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PlaceValueBoard(
              key: const ValueKey('board'),
              places: n >= 100 ? 3 : 2,
              cell: n >= 100 ? 14 : 18,
              moveDuration: Duration.zero,
              counters: showCounters
                  ? (
                      h: round.countedOf(BlockKind.hundred, everything: reveal),
                      t: round.countedOf(BlockKind.ten, everything: reveal),
                      u: round.countedOf(BlockKind.unit, everything: reveal),
                    )
                  : null,
              blocks: [
                for (final b in round.blocks)
                  BoardBlock(b.id, b.kind, counted: reveal || round.counted.contains(b.id)),
              ],
              onBlockTap: (b) => _tap(context, b.id, b.kind),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 44,
              child: reveal
                  ? Text(
                      frenchNumberWord(n),
                      key: const ValueKey('word'),
                      style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w600, color: AppColors.ink),
                    )
                  : null,
            ),
          ],
        );
      },
    );
  }
}
