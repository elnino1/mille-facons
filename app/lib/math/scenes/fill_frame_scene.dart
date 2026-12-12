import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/praise.dart';
import '../../shared/ui/app_theme.dart';
import '../../shared/ui/widgets.dart';
import '../number_words.dart';
import '../representations/ten_frame.dart';
import 'scene_base.dart';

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
    widget.controller.say('Il y a ${spokenNumber(_k)} jetons. Touche les cases vides pour arriver à dix.');
  }

  void _finishRound({required bool hinted}) {
    setState(() => _done = true);
    final facts = '${spokenNumber(_k)} et ${spokenNumber(10 - _k)} font dix.';
    widget.controller.speak(hinted
        ? '${praise(PraiseStrategy.tried)} $facts'
        : '${praise(PraiseStrategy.filled)} $facts');
  }

  void _onCell(int i) {
    if (_done || i < _k) return;
    setState(() {
      if (!_mine.add(i)) _mine.remove(i);
    });
    final total = _k + _mine.length;
    if (total == 10) {
      _finishRound(hinted: _hintLevel > 0);
    } else {
      widget.controller.speak(spokenNumber(total));
    }
  }

  void _onDontKnow() {
    if (_done) return;
    if (_hintLevel == 0) {
      setState(() => _hintLevel = 1);
      widget.controller.speak(
          '${praise(PraiseStrategy.tried)} Regarde les cases vides : il en manque ${spokenNumber(10 - _k)}. Touche-les.');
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
                  TenFrame(
                    key: ValueKey('frame$_index'),
                    filled: {for (var i = 0; i < _k; i++) i},
                    accent: _mine,
                    labels: labels,
                    onCellTap: _onCell,
                    width: 560,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 64,
                    child: _done
                        ? Text('$_k + ${10 - _k} = 10',
                            key: const ValueKey('equation'),
                            style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w600, color: AppColors.ink))
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text('Complète jusqu\'à 10', style: Theme.of(context).textTheme.headlineMedium),
        ),
        SizedBox(
          height: 96,
          child: _done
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
