import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/audio_service.dart';
import '../../shared/praise.dart';
import '../../shared/ui/app_theme.dart';
import '../../shared/ui/equation.dart';
import '../../shared/ui/widgets.dart';
import '../base_ten.dart';
import '../representations/base_ten_blocks.dart';
import '../texts_fr.dart';
import 'scene_base.dart';
import 'scene_layout.dart';

/// The voice gives a number; the child builds it with "+ / −" buttons for
/// cubes, rods and flats. 10 cubes merge into a rod and 10 rods into a flat
/// by themselves (always on), with a short spoken note.
class BuildNumberScene extends StatefulWidget {
  const BuildNumberScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  /// Four targets: two 2-digit numbers, then two 3-digit ones (one with a zero).
  static List<int> plan(Random rng) {
    int between(int a, int b) => a + rng.nextInt(b - a + 1);
    final first = between(12, 39);
    var second = between(41, 98);
    if (second % 10 == 0) second++;
    final third = between(1, 8) * 100 + between(1, 9) * 10 + between(1, 9);
    final withZero = between(1, 9) * 100 + (rng.nextBool() ? between(1, 9) : between(1, 9) * 10);
    return [first, second, third, withZero];
  }

  @override
  State<BuildNumberScene> createState() => _BuildNumberSceneState();
}

class _BuildNumberSceneState extends State<BuildNumberScene> with SceneHelpers {
  late final List<int> _plan = BuildNumberScene.plan(widget.random ?? Random());
  int _index = 0;
  int _h = 0, _t = 0, _u = 0;
  bool _showTarget = false;
  bool _hinted = false;
  bool _solved = false;
  int _misses = 0;

  int get _target => _plan[_index];
  int get _value => placeValueOf(_h, _t, _u);
  bool get _threeDigits => _target >= 100;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _start() {
    if (!mounted) return;
    widget.controller.setDontKnow(_onDontKnow);
    widget.controller.say(Fr.buildSpoken(_target), caption: Fr.buildCaption(_target));
  }

  /// [place]: 0 units, 1 tens, 2 hundreds; [delta] +1 or -1.
  void _change(int place, int delta) {
    if (_solved) return;
    final counts = [_u, _t, _h];
    counts[place] += delta;
    if (counts[place] < 0) return;
    final r = autoMerge(counts[2], counts[1], counts[0]);
    if (r.h > 9) return;
    setState(() {
      _h = r.h;
      _t = r.t;
      _u = r.u;
    });
    if (r.rodsMerged) {
      widget.controller.sfx(Sfx.merge);
      widget.controller.speak(Fr.buildRodsMerged);
    } else if (r.cubesMerged) {
      widget.controller.sfx(Sfx.merge);
      widget.controller.speak(Fr.buildCubesMerged);
    } else {
      widget.controller.sfx(Sfx.tap);
    }
  }

  void _validate() {
    if (_solved) return;
    if (_value == _target) {
      setState(() => _solved = true);
      widget.controller.sfx(Sfx.correct);
      final strategy = _hinted ? PraiseStrategy.tried : (_misses > 0 ? PraiseStrategy.retried : PraiseStrategy.built);
      widget.controller.speak('${praise(strategy)} ${Fr.buildSolved(_target)}');
    } else {
      _misses++;
      widget.controller.sfx(Sfx.select);
      widget.controller.say(
        '${praiseGen.calmIntro()} ${Fr.buildCompare(_target, _h, _t, _u)}',
        caption: Fr.buildCompareCaption,
      );
    }
  }

  void _onDontKnow() {
    if (_solved) return;
    setState(() {
      _hinted = true;
      _showTarget = true;
    });
    widget.controller.say(
      '${praise(PraiseStrategy.tried)} ${Fr.buildDontKnow(_target)}',
      caption: Fr.buildDontKnowCaption,
    );
  }

  void _next() {
    if (_index + 1 >= _plan.length) {
      widget.controller.finish();
      return;
    }
    setState(() {
      _index++;
      _h = _t = _u = 0;
      _showTarget = false;
      _hinted = false;
      _solved = false;
      _misses = 0;
    });
    _start();
  }

  Widget _equation() {
    final terms = <Object?>[];
    void add(int v, Color chip) {
      if (v == 0) return;
      if (terms.isNotEmpty) terms.add('+');
      terms.add(EqNum(v, chip: chip.withValues(alpha: 0.22)));
    }

    add(_h * 100, AppColors.hundred);
    add(_t * 10, AppColors.ten);
    add(_u, AppColors.unit);
    if (terms.isEmpty) terms.add(0);
    terms
      ..add('=')
      ..add(_value);
    return Equation(terms, key: const ValueKey('equation'), size: 40);
  }

  Widget _column(int place) {
    final kind = BlockKind.ofPlace(place);
    final shape = Fr.buildShapes[place];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RoundIconButton(
          key: ValueKey('plus-$place'),
          icon: Icons.add,
          semanticLabel: Fr.buildPlusLabel(shape),
          color: AppColors.placeValue(place).withValues(alpha: 0.35),
          onPressed: () => _change(place, 1),
          size: 68,
        ),
        Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: BlockIcon(kind, size: 52)),
        RoundIconButton(
          key: ValueKey('minus-$place'),
          icon: Icons.remove,
          semanticLabel: Fr.buildMinusLabel(shape),
          color: AppColors.line.withValues(alpha: 0.6),
          onPressed: () => _change(place, -1),
          size: 68,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final places = _threeDigits ? 3 : 2;
    return SceneLayout(
      progress: ProgressDots(total: _plan.length, current: _index),
      visual: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 190,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: BaseTenBlocks(hundreds: _h, tens: _t, units: _u, cell: 5.5, key: const ValueKey('blocks')),
              ),
            ),
            const SizedBox(height: 10),
            PlaceValueTable(key: const ValueKey('mine'), hundreds: _h, tens: _t, units: _u, places: places, digitSize: 44),
            SizedBox(
              height: 166,
              child: _showTarget
                  ? Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(Fr.buildTargetLabel, style: TextStyle(fontSize: 18, color: AppColors.inkSoft)),
                          PlaceValueTable.number(_target,
                              key: const ValueKey('target'), places: places, digitSize: 30),
                        ],
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
      question: SizedBox(height: 70, child: Center(child: _equation())),
      controls: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var p = places - 1; p >= 0; p--) Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: _column(p)),
          ],
        ),
      ),
      action: _solved
          ? NextSlot(onPressed: _next)
          : SizedBox(
              height: 88,
              child: Center(
                child: BigButton(
                  key: const ValueKey('validate'),
                  onPressed: _validate,
                  icon: Icons.check,
                  color: AppColors.unit,
                  semanticLabel: Fr.buildValidate,
                  minSize: 72,
                ),
              ),
            ),
    );
  }
}
