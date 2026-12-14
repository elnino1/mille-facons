import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/audio_service.dart';
import '../../shared/praise.dart';
import '../../shared/ui/widgets.dart';
import '../representations/base_ten_blocks.dart';
import '../representations/place_value_board.dart';
import '../number_words.dart';
import '../texts_fr.dart';
import 'scene_base.dart';
import 'scene_layout.dart';

/// Loose cubes in the Unités column: the child taps 10 of them and they slide
/// together into a rod that moves to the Dizaines column (the same move as
/// « Regrouper » in Casse la barre). At the end "3 paquets de 10 et 4 tout
/// seuls : 34" while the counters under the columns follow.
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
  late List<BoardBlock> _blocks = _cubes();
  int _nextId = 1000;
  final List<int> _selected = [];
  Set<int> _hint = {};
  int _rods = 0;
  bool _merging = false;
  bool _hinted = false;
  bool _done = false;
  Timer? _timer;

  int get _total => _plan[_index];
  int get _loose => _blocks.where((b) => b.kind == BlockKind.unit).length;

  List<BoardBlock> _cubes() => [for (var i = 0; i < _total; i++) BoardBlock(i, BlockKind.unit)];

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

  void _onBlock(BoardBlock b) {
    if (_done || _merging || b.kind != BlockKind.unit) return;
    setState(() {
      if (!_selected.remove(b.id)) {
        if (_selected.length >= 10) return;
        _selected.add(b.id);
      }
    });
    widget.controller.sfx(Sfx.select);
    if (_selected.contains(b.id)) {
      widget.controller.speak(spokenNumber(_selected.length), interrupt: false);
    }
    if (_selected.length == 10) _merge();
  }

  void _merge() {
    final ids = List<int>.of(_selected);
    final delay = motionDuration(context, 900);
    setState(() {
      _merging = delay != Duration.zero;
      _blocks = [
        for (final b in _blocks)
          if (!ids.contains(b.id)) b,
        BoardBlock(_nextId++, BlockKind.ten, absorbs: ids),
      ];
      _selected.clear();
      _hint = {};
      _rods++;
    });
    widget.controller.sfx(Sfx.merge);
    widget.controller.speak(Fr.packMerged, interrupt: false);
    if (_loose < 10) _finishRound();
    if (_merging) {
      _timer = Timer(delay, () {
        if (mounted) setState(() => _merging = false);
      });
    }
  }

  void _finishRound() {
    setState(() => _done = true);
    final text = '${praise(_hinted ? PraiseStrategy.tried : PraiseStrategy.grouped)} ${Fr.packDone(_rods, _loose)}';
    widget.controller.say(text, caption: Fr.packDoneCaption(_rods, _loose), interrupt: false);
  }

  void _onDontKnow() {
    if (_done || _merging) return;
    final open = [for (final b in _blocks) if (b.kind == BlockKind.unit) b.id];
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
      _blocks = _cubes();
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
    return SceneLayout(
      progress: ProgressDots(total: _plan.length, current: _index),
      visual: PlaceValueBoard(
        key: ValueKey('board$_index'),
        places: 2,
        cell: 20,
        blocks: [
          for (final b in _blocks)
            BoardBlock(
              b.id,
              b.kind,
              highlight: _selected.contains(b.id) || _hint.contains(b.id),
              absorbs: b.absorbs,
            ),
        ],
        minRodRows: 1,
        moveDuration: motionDuration(context, 650),
        counters: (h: 0, t: _rods, u: _loose),
        onBlockTap: _onBlock,
      ),
      action: NextSlot(onPressed: _done ? _next : null),
    );
  }
}
