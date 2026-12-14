import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/praise.dart';
import '../../shared/ui/widgets.dart';
import '../representations/base_ten_blocks.dart';
import '../number_words.dart';
import '../texts_fr.dart';
import 'scene_base.dart';
import 'scene_layout.dart';

/// Loose cubes: the child taps 10 of them, they merge into a rod. At the end
/// "3 paquets de 10 et 4 tout seuls : 34" while the place-value table fills.
class PackScene extends StatefulWidget {
  const PackScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  /// Numbers of cubes: 12 first (the easiest), then two others (12..45, never
  /// a multiple of ten so that some cubes stay alone).
  static List<int> plan(Random rng) {
    final others = [for (var n = 15; n <= 45; n++) if (n % 10 != 0) n]..shuffle(rng);
    return [12, ...others.take(2)];
  }

  @override
  State<PackScene> createState() => _PackSceneState();
}

class _PackSceneState extends State<PackScene> with SceneHelpers {
  late final List<int> _plan = PackScene.plan(widget.random ?? Random());
  int _index = 0;
  final Set<int> _merged = {};
  final Set<int> _selected = {};
  Set<int> _hint = {};
  int _rods = 0;
  bool _merging = false;
  bool _hinted = false;
  bool _done = false;
  Timer? _timer;

  int get _total => _plan[_index];
  int get _loose => _total - _merged.length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    if (!mounted) return;
    widget.controller.setDontKnow(_onDontKnow);
    widget.controller.say(Fr.packSpoken, caption: Fr.packCaption);
  }

  void _onCube(int i) {
    if (_done || _merging || _merged.contains(i)) return;
    setState(() {
      if (!_selected.remove(i)) {
        if (_selected.length >= 10) return;
        _selected.add(i);
      }
    });
    if (_selected.contains(i)) {
      widget.controller.speak(spokenNumber(_selected.length), interrupt: false);
    }
    if (_selected.length == 10) _merge();
  }

  void _merge() {
    final delay = motionDuration(context, 380);
    setState(() => _merging = true);
    void apply() {
      if (!mounted) return;
      setState(() {
        _merged.addAll(_selected);
        _selected.clear();
        _hint = {};
        _rods++;
        _merging = false;
      });
      widget.controller.speak(Fr.packMerged, interrupt: false);
      if (_loose < 10) _finishRound();
    }

    if (delay == Duration.zero) {
      apply();
    } else {
      _timer = Timer(delay, apply);
    }
  }

  void _finishRound() {
    setState(() => _done = true);
    final text = '${praise(_hinted ? PraiseStrategy.tried : PraiseStrategy.grouped)} ${Fr.packDone(_rods, _loose)}';
    widget.controller.say(text, caption: Fr.packDoneCaption(_rods, _loose), interrupt: false);
  }

  void _onDontKnow() {
    if (_done || _merging) return;
    final open = [for (var i = 0; i < _total; i++) if (!_merged.contains(i)) i];
    final pick = <int>{..._selected};
    for (final i in open) {
      if (pick.length >= 10) break;
      pick.add(i);
    }
    setState(() {
      _hinted = true;
      _hint = pick;
    });
    widget.controller.speak('${praise(PraiseStrategy.tried)} ${Fr.packHint}');
  }

  void _next() {
    if (_index + 1 >= _plan.length) {
      widget.controller.finish();
      return;
    }
    setState(() {
      _index++;
      _merged.clear();
      _selected.clear();
      _hint = {};
      _rods = 0;
      _hinted = false;
      _done = false;
    });
    widget.controller.say(Fr.packSpoken, caption: Fr.packCaption);
  }

  @override
  Widget build(BuildContext context) {
    final cell = 28.0;
    final cubes = [for (var i = 0; i < _total; i++) if (!_merged.contains(i)) i];
    return SceneLayout(
      progress: ProgressDots(total: _plan.length, current: _index),
      visual: SizedBox(
        width: 580,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              key: const ValueKey('rods'),
              height: 140,
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 10,
                children: [
                  for (var r = 0; r < _rods; r++)
                    TweenAnimationBuilder<double>(
                      key: ValueKey('rod$r'),
                      tween: Tween(begin: 0.4, end: 1),
                      duration: motionDuration(context, 450),
                      curve: Curves.elasticOut,
                      builder: (context, v, child) => Transform.scale(scale: v, alignment: Alignment.bottomCenter, child: child),
                      child: const BlockView(BlockKind.ten, cell: 11, tapPadding: 0, semanticLabel: 'paquet de dix'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              key: const ValueKey('cubes'),
              alignment: WrapAlignment.center,
              children: [
                for (final i in cubes)
                  AnimatedScale(
                    key: ValueKey('cube$i'),
                    scale: (_merging && _selected.contains(i)) ? 0.1 : 1,
                    duration: motionDuration(context, 350),
                    child: Transform.translate(
                      offset: Offset(0, _selected.contains(i) ? -6 : 0),
                      child: BlockView(
                        BlockKind.unit,
                        cell: cell,
                        tapPadding: 8,
                        highlight: _selected.contains(i) || _hint.contains(i),
                        onTap: () => _onCube(i),
                        semanticLabel: 'cube',
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      question: PlaceValueTable(
        key: const ValueKey('table'),
        hundreds: 0,
        tens: _rods,
        units: _loose,
        places: 2,
        digitSize: 40,
      ),
      action: NextSlot(onPressed: _done ? _next : null),
    );
  }
}
