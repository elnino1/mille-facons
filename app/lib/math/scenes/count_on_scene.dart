import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/audio_service.dart';
import '../../shared/praise.dart';
import '../../shared/ui/widgets.dart';
import '../answer_choices.dart';
import '../number_words.dart';
import '../representations/counters.dart';
import '../texts_fr.dart';
import '../../shared/ui/equation.dart';
import 'scene_base.dart';
import 'scene_layout.dart';

enum _Stage { counting, question, solved }

/// A closed box labelled N plus a few loose counters. The child taps each
/// counter; the voice counts from N + 1. Then "combien en tout ?".
class CountOnScene extends StatefulWidget {
  const CountOnScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  /// (box number, loose counters). The first item is the easiest.
  static List<(int, int)> plan(Random rng) {
    final boxes = [4, 5, 6, 7]..shuffle(rng);
    return [
      (5, 1),
      (boxes[0], 2),
      (boxes[1], 2 + rng.nextInt(2)),
      (boxes[2], 3),
    ];
  }

  @override
  State<CountOnScene> createState() => _CountOnSceneState();
}

class _CountOnSceneState extends State<CountOnScene> with SceneHelpers {
  late final List<(int, int)> _plan = CountOnScene.plan(widget.random ?? Random());
  late List<int> _choices;
  int _index = 0;
  int _tapped = 0;
  final Set<int> _tappedIdx = {};
  _Stage _stage = _Stage.counting;
  final Set<int> _tries = {};
  bool _hinted = false;

  int get _box => _plan[_index].$1;
  int get _loose => _plan[_index].$2;
  int get _total => _box + _loose;

  @override
  void initState() {
    super.initState();
    _prepare();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _prepare() {
    _choices = generateChoices(_total, min: 2, max: 10, random: widget.random);
  }

  void _start() {
    if (!mounted) return;
    widget.controller.setDontKnow(_onDontKnow);
    widget.controller.say(Fr.countOnSpoken(_box), caption: Fr.countOnCaption(_box));
  }

  String _countFrom() =>
      [for (var i = 1; i <= _loose; i++) spokenNumber(_box + i)].join(', ');

  void _askQuestion(String spokenBefore) {
    setState(() => _stage = _Stage.question);
    // Queued: the last number is heard before the question.
    widget.controller.say('$spokenBefore ${Fr.countOnQuestionSpoken}',
        caption: Fr.countOnQuestionCaption, interrupt: false);
  }

  void _tapCounter(int i) {
    if (_stage != _Stage.counting || _tappedIdx.contains(i)) return;
    setState(() {
      _tappedIdx.add(i);
      _tapped++;
    });
    widget.controller.sfx(Sfx.tap);
    final n = _box + _tapped;
    if (_tapped == _loose) {
      _askQuestion('${spokenNumber(n)}.');
    } else {
      widget.controller.speak(spokenNumber(n), interrupt: false);
    }
  }

  void _onDontKnow() {
    if (_stage == _Stage.solved) return;
    final wasCounting = _stage == _Stage.counting;
    setState(() {
      _hinted = true;
      _tappedIdx.addAll([for (var i = 0; i < _loose; i++) i]);
      _tapped = _loose;
      _stage = _Stage.question;
    });
    final hint = Fr.countOnHint(_box, _countFrom(), _total);
    widget.controller.speak('${praise(PraiseStrategy.tried)} $hint');
    if (wasCounting) {
      widget.controller.remember('$hint ${Fr.countOnQuestionSpoken}', caption: Fr.countOnQuestionCaption);
    }
  }

  void _onChoice(int value) {
    if (_stage != _Stage.question) return;
    if (value == _total) {
      final retried = _tries.isNotEmpty;
      setState(() => _stage = _Stage.solved);
      widget.controller.sfx(Sfx.correct);
      final strategy = _hinted ? null : (retried ? PraiseStrategy.retried : PraiseStrategy.countedOn);
      final extra = Fr.countOnSolved(_box, _loose, _total);
      widget.controller.speak(
          strategy == null ? extra : '${praise(strategy, {'n': spokenNumber(_box)})} $extra');
    } else {
      widget.controller.sfx(Sfx.select);
      setState(() => _tries.add(value));
      widget.controller
          .speak('${praiseGen.calmIntro()} ${Fr.countOnRetry(_box, _countFrom())} ${praiseGen.retryInvitation()}');
    }
  }

  void _next() {
    if (_index + 1 >= _plan.length) {
      widget.controller.finish();
      return;
    }
    setState(() {
      _index++;
      _tapped = 0;
      _tappedIdx.clear();
      _tries.clear();
      _hinted = false;
      _stage = _Stage.counting;
      _prepare();
    });
    _start();
  }

  @override
  Widget build(BuildContext context) {
    final showEquation = _stage == _Stage.solved || _hinted;
    final canNext = _stage == _Stage.solved || _hinted;
    return SceneLayout(
      progress: ProgressDots(total: _plan.length, current: _index),
      visual: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          NumberBox(value: _box, size: 170),
          const SizedBox(width: 48),
          for (var i = 0; i < _loose; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: CounterToken(
                key: ValueKey('counter$i'),
                size: 84,
                selected: _tappedIdx.contains(i),
                label: _tappedIdx.contains(i) ? '${_box + _tappedIdx.toList().indexOf(i) + 1}' : null,
                onTap: () => _tapCounter(i),
              ),
            ),
        ],
      ),
      question: SizedBox(
        height: 84,
        child: _stage == _Stage.counting
            ? null
            : Center(
                child: Equation(
                  [_box, '+', _loose, '=', showEquation ? _total : null],
                  key: const ValueKey('equation'),
                ),
              ),
      ),
      controls: SizedBox(
        height: 110,
        child: _stage == _Stage.counting
            ? null
            : ChoiceRow(
                children: [
                  for (final c in _choices)
                    ChoiceButton(
                      value: c,
                      state: _tries.contains(c)
                          ? ChoiceState.dimmed
                          : (_stage == _Stage.solved && c == _total ? ChoiceState.correct : ChoiceState.normal),
                      onTap: () => _onChoice(c),
                    ),
                ],
              ),
      ),
      action: NextSlot(onPressed: canNext ? _next : null),
    );
  }
}
