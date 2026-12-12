import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';

import '../../shared/praise.dart';
import '../../shared/settings.dart';
import '../../shared/speech_service.dart';
import '../../shared/ui/app_theme.dart';
import '../../shared/ui/widgets.dart';
import '../answer_choices.dart';

/// Bridge between a running scene and the scene player (top bar, bottom bar).
class SceneController extends ChangeNotifier {
  SceneController(this._speech);

  final SpeechService _speech;
  String instruction = '';

  /// One short line shown in large text under the top bar: the written
  /// reminder of the current instruction.
  String caption = '';
  VoidCallback? onDontKnow;
  VoidCallback? onFinished;
  bool _disposed = false;

  /// Speaks [text] and remembers it as the instruction replayed by "repeat".
  /// [caption] is the written reminder (defaults to [text]). With
  /// `interrupt: false` the text waits for what is already being said.
  void say(String text, {String? caption, bool interrupt = true}) {
    instruction = text;
    this.caption = caption ?? text;
    _speech.speak(text, interrupt: interrupt);
    if (!_disposed) notifyListeners();
  }

  /// Changes the instruction replayed by "repeat" and its written reminder,
  /// without speaking.
  void remember(String text, {String? caption}) {
    instruction = text;
    this.caption = caption ?? text;
    if (!_disposed) notifyListeners();
  }

  /// Speaks without changing the instruction to repeat. Use `interrupt: false`
  /// when counting so that every number is heard in order.
  void speak(String text, {bool interrupt = true}) => _speech.speak(text, interrupt: interrupt);

  void repeat() {
    if (instruction.isNotEmpty) _speech.speak(instruction);
  }

  /// Sets (or clears) the "je ne sais pas" handler; the player shows the
  /// button whenever a handler is set.
  void setDontKnow(VoidCallback? handler) {
    onDontKnow = handler;
    if (_disposed) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!_disposed) notifyListeners();
    });
  }

  void finish() => onFinished?.call();

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Mixin with shortcuts shared by scene states.
mixin SceneHelpers<T extends StatefulWidget> on State<T> {
  late final PraiseGenerator praiseGen = PraiseGenerator(Random());

  String get childName => context.read<SettingsStore>().value.name;

  String praise(PraiseStrategy s, [Map<String, Object> args = const {}]) =>
      praiseGen.praise(s, name: childName, args: args);
}

enum QuizPhase { asking, wrong, hint, solved }

/// One question of a [QuizScene].
class QuizRound {
  QuizRound({
    required this.answer,
    required this.min,
    required this.max,
    required this.prompt,
    required this.spokenPrompt,
    required this.visual,
    required this.explanation,
    required this.hintSpeech,
    required this.strategy,
    this.praiseArgs = const {},
    this.solvedExtra = '',
  }) : choices = generateChoices(answer, min: min, max: max);

  final int answer;
  final int min;
  final int max;

  /// Short written reminder of the instruction, shown by the scene player.
  final String prompt;

  /// Spoken instruction (also replayed by the repeat button).
  final String spokenPrompt;
  final Widget Function(BuildContext context, QuizPhase phase) visual;

  /// Spoken after a different answer (no judgement, just the picture).
  final String explanation;

  /// Spoken when the child says "je ne sais pas".
  final String hintSpeech;
  final PraiseStrategy strategy;
  final Map<String, Object> praiseArgs;

  /// Spoken after the praise on a correct answer.
  final String solvedExtra;
  final List<int> choices;
}

/// Generic "look, choose among 3" flow with calm feedback:
/// - another answer: the visual explains, the voice describes, the child tries again;
/// - "je ne sais pas": a visual hint, then progress is still earned;
/// - correct: spoken praise specific to the strategy.
class QuizScene extends StatefulWidget {
  const QuizScene({super.key, required this.controller, required this.rounds, this.finalPage});

  final SceneController controller;
  final List<QuizRound> rounds;

  /// Optional page shown after the last round, before the scene finishes.
  final Widget Function(BuildContext context, VoidCallback finish)? finalPage;

  @override
  State<QuizScene> createState() => _QuizSceneState();
}

class _QuizSceneState extends State<QuizScene> with SceneHelpers {
  int _index = 0;
  QuizPhase _phase = QuizPhase.asking;
  final Set<int> _tried = {};
  bool _hinted = false;
  bool _showFinal = false;

  QuizRound get _round => widget.rounds[_index];
  bool get _canGoNext => _phase == QuizPhase.solved || _hinted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startRound());
  }

  void _startRound() {
    if (!mounted) return;
    widget.controller.setDontKnow(_onDontKnow);
    widget.controller.say(_round.spokenPrompt, caption: _round.prompt);
  }

  void _onDontKnow() {
    if (_phase == QuizPhase.solved) return;
    setState(() {
      _hinted = true;
      _phase = QuizPhase.hint;
    });
    widget.controller.speak('${praise(PraiseStrategy.tried)} ${_round.hintSpeech}');
  }

  void _onChoice(int value) {
    if (_phase == QuizPhase.solved) return;
    if (value == _round.answer) {
      final retried = _tried.isNotEmpty;
      final strategy = _hinted ? PraiseStrategy.tried : (retried ? PraiseStrategy.retried : _round.strategy);
      setState(() => _phase = QuizPhase.solved);
      final text = _hinted
          ? _round.solvedExtra
          : '${praise(strategy, _round.praiseArgs)} ${_round.solvedExtra}';
      widget.controller.speak(text);
    } else {
      setState(() {
        _tried.add(value);
        _phase = QuizPhase.wrong;
      });
      widget.controller.speak(
        '${praiseGen.calmIntro()} ${_round.explanation} ${praiseGen.retryInvitation()}',
      );
    }
  }

  void _next() {
    if (_index + 1 >= widget.rounds.length) {
      if (widget.finalPage != null) {
        widget.controller.setDontKnow(null);
        setState(() => _showFinal = true);
      } else {
        widget.controller.finish();
      }
      return;
    }
    setState(() {
      _index++;
      _phase = QuizPhase.asking;
      _tried.clear();
      _hinted = false;
    });
    _startRound();
  }

  @override
  Widget build(BuildContext context) {
    if (_showFinal) return widget.finalPage!(context, widget.controller.finish);
    final round = _round;
    return Column(
      children: [
        _ProgressDots(total: widget.rounds.length, current: _index),
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: KeyedSubtree(
                key: ValueKey('round$_index'),
                child: round.visual(context, _phase),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 20,
            runSpacing: 12,
            children: [
              for (final c in round.choices)
                ChoiceButton(
                  value: c,
                  state: _tried.contains(c)
                      ? ChoiceState.dimmed
                      : (_phase == QuizPhase.solved && c == round.answer ? ChoiceState.correct : ChoiceState.normal),
                  onTap: () => _onChoice(c),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 88,
          child: _canGoNext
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

class _ProgressDots extends StatelessWidget {
  const _ProgressDots({required this.total, required this.current});
  final int total;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < total; i++)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 5),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i <= current ? AppColors.accent : AppColors.line,
              ),
            ),
        ],
      ),
    );
  }
}
