import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/praise.dart';
import '../../shared/ui/app_theme.dart';
import '../../shared/ui/widgets.dart';
import '../answer_choices.dart';
import '../number_words.dart';
import '../representations/counters.dart';
import 'scene_base.dart';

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
    widget.controller.say(
        'Il y a ${spokenNumber(_box)} dans la boîte. Touche chaque jeton, on compte à partir de ${spokenNumber(_box)}.');
  }

  String _countFrom() =>
      [for (var i = 1; i <= _loose; i++) spokenNumber(_box + i)].join(', ');

  void _askQuestion(String spokenBefore) {
    setState(() => _stage = _Stage.question);
    widget.controller.say('$spokenBefore Combien y en a-t-il en tout ?');
  }

  void _tapCounter(int i) {
    if (_stage != _Stage.counting || _tappedIdx.contains(i)) return;
    setState(() {
      _tappedIdx.add(i);
      _tapped++;
    });
    final n = _box + _tapped;
    if (_tapped == _loose) {
      _askQuestion('${spokenNumber(n)}.');
    } else {
      widget.controller.speak(spokenNumber(n));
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
    final hint = 'La boîte reste fermée : il y a ${spokenNumber(_box)}. Ensuite : ${_countFrom()}. '
        'Ça fait ${spokenNumber(_total)}.';
    widget.controller.speak('${praise(PraiseStrategy.tried)} $hint');
    if (wasCounting) widget.controller.instruction = '$hint Combien y en a-t-il en tout ?';
  }

  void _onChoice(int value) {
    if (_stage != _Stage.question) return;
    if (value == _total) {
      final retried = _tries.isNotEmpty;
      setState(() => _stage = _Stage.solved);
      final strategy = _hinted ? null : (retried ? PraiseStrategy.retried : PraiseStrategy.countedOn);
      final extra = '${spokenNumber(_box)} et ${spokenNumber(_loose)} font ${spokenNumber(_total)}.';
      widget.controller.speak(
          strategy == null ? extra : '${praise(strategy, {'n': spokenNumber(_box)})} $extra');
    } else {
      setState(() => _tries.add(value));
      widget.controller.speak('${praiseGen.calmIntro()} La boîte reste fermée, il y a ${spokenNumber(_box)}. '
          'On continue : ${_countFrom()}. ${praiseGen.retryInvitation()}');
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
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < _plan.length; i++)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i <= _index ? AppColors.accent : AppColors.line,
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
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
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 64,
                    child: _stage == _Stage.counting
                        ? null
                        : Text(
                            showEquation ? '$_box + $_loose = $_total' : '$_box + $_loose = ?',
                            key: const ValueKey('equation'),
                            style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w600, color: AppColors.ink),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            _stage == _Stage.counting ? 'Touche les jetons' : 'Combien en tout ?',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        SizedBox(
          height: 110,
          child: _stage == _Stage.counting
              ? null
              : Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 20,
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
        SizedBox(
          height: 88,
          child: canNext
              ? Center(
                  child: BigButton(
                    key: const ValueKey('next'),
                    onPressed: _next,
                    icon: Icons.arrow_forward,
                    semanticLabel: 'Suite',
                  ),
                )
              : null,
        ),
      ],
    );
  }
}
