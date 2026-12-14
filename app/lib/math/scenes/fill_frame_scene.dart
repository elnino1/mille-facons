import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/audio_service.dart';
import '../../shared/praise.dart';
import '../../shared/ui/app_theme.dart';
import '../number_words.dart';
import '../representations/ten_frame.dart';
import '../texts_fr.dart';
import '../../shared/ui/equation.dart';
import 'scene_base.dart';
import 'scene_layout.dart';

/// Ten-frame with k filled cells: the child taps empty cells to reach 10.
class FillFrameScene extends StatefulWidget {
  const FillFrameScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  /// Number of filled cells per round; 9 (one missing) first.
  static List<int> plan(Random rng) => [9, ...([5, 6, 7, 8, 4]..shuffle(rng)).take(4)];

  @override
  State<FillFrameScene> createState() => _FillFrameSceneState();
}

class _FillFrameSceneState extends State<FillFrameScene> with SceneHelpers {
  late final List<int> _plan = FillFrameScene.plan(widget.random ?? Random());
  int _index = 0;
  final Set<int> _mine = {};
  int _hintLevel = 0;
  bool _done = false;

  int get _k => _plan[_index];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _start() {
    if (!mounted) return;
    widget.controller.setDontKnow(_onDontKnow);
    widget.controller.say(Fr.fillSpoken(_k), caption: Fr.fillCaption);
  }

  void _finishRound({required bool hinted}) {
    setState(() => _done = true);
    widget.controller.sfx(Sfx.correct);
    final facts = Fr.fillFacts(_k);
    // Queued: the last counted number is heard before the praise.
    widget.controller.speak(
      hinted ? '${praise(PraiseStrategy.tried)} $facts' : '${praise(PraiseStrategy.filled)} $facts',
      interrupt: false,
    );
  }

  void _onCell(int i) {
    if (_done || i < _k) return;
    setState(() {
      if (!_mine.add(i)) _mine.remove(i);
    });
    widget.controller.sfx(Sfx.tap);
    final total = _k + _mine.length;
    if (total == 10) {
      _finishRound(hinted: _hintLevel > 0);
    } else {
      widget.controller.speak(spokenNumber(total), interrupt: false);
    }
  }

  void _onDontKnow() {
    if (_done) return;
    if (_hintLevel == 0) {
      setState(() => _hintLevel = 1);
      widget.controller.speak('${praise(PraiseStrategy.tried)} ${Fr.fillHint(10 - _k)}');
    } else {
      setState(() {
        _hintLevel = 2;
        _mine.addAll([for (var i = _k; i < 10; i++) i]);
      });
      _finishRound(hinted: true);
    }
  }

  void _next() {
    if (_index + 1 >= _plan.length) {
      widget.controller.finish();
      return;
    }
    setState(() {
      _index++;
      _mine.clear();
      _hintLevel = 0;
      _done = false;
    });
    _start();
  }

  @override
  Widget build(BuildContext context) {
    final labels = <int, String>{};
    if (_hintLevel >= 1 && !_done) {
      var n = 1;
      for (var i = _k; i < 10; i++) {
        if (!_mine.contains(i)) labels[i] = '${n++}';
      }
    }
    return SceneLayout(
      progress: ProgressDots(total: _plan.length, current: _index),
      visual: TenFrame(
        key: ValueKey('frame$_index'),
        filled: {for (var i = 0; i < _k; i++) i},
        accent: _mine,
        labels: labels,
        onCellTap: _onCell,
        width: 560,
      ),
      question: _RunningCount(start: _k, added: _mine.length, done: _done),
      action: NextSlot(onPressed: _done ? _next : null, height: 96),
    );
  }
}

/// Live count next to the frame: [start] green + [added] yellow = total, then
/// "il en manque n" or, when full, "4 et 6 font 10".
class _RunningCount extends StatelessWidget {
  const _RunningCount({required this.start, required this.added, required this.done});
  final int start;
  final int added;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final total = start + added;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Equation(
          [EqNum(start, chip: AppColors.unit), '+', EqNum(added, chip: AppColors.warm), '=', total],
          key: const ValueKey('running'),
          size: 44,
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 48,
          child: Text(
            done ? Fr.fillDone(start) : Fr.fillMissing(10 - total),
            key: const ValueKey('missing'),
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.ink),
          ),
        ),
      ],
    );
  }
}
