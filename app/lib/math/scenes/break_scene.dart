import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/audio_service.dart';
import '../../shared/praise.dart';
import '../../shared/ui/app_theme.dart';
import '../../shared/ui/widgets.dart';
import '../representations/base_ten_blocks.dart';
import '../representations/place_value_board.dart';
import '../texts_fr.dart';
import 'scene_base.dart';
import 'scene_layout.dart';

enum _Stage { rod, flat, question }

/// A rod breaks into its 10 cubes, a flat into its 10 rods, in the columns
/// Centaines / Dizaines / Unités. The pieces slide from where the block was to
/// their column, so the child sees that it is the same blocks: "Une dizaine,
/// c'est dix unités. C'est pareil." Rods that came from a flat can be broken
/// too, and « Regrouper » slides ten cubes into a rod (ten rods into a flat).
/// Ends with a short question.
class BreakScene extends StatefulWidget {
  const BreakScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  @override
  State<BreakScene> createState() => _BreakSceneState();
}

class _BreakSceneState extends State<BreakScene> with SceneHelpers {
  _Stage _stage = _Stage.rod;
  List<BoardBlock> _blocks = const [BoardBlock(0, BlockKind.ten)];
  int _nextId = 1;
  Timer? _busy;

  /// The big block of the stage was broken at least once: "suite" appears.
  bool _broken = false;
  bool _solved = false;
  bool _hinted = false;
  final Set<int> _tried = {};

  /// 5, 10, 100 in a fixed order, like the question says.
  static const _choices = [5, 10, 100];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.controller.setDontKnow(_onDontKnow);
      widget.controller.say(Fr.breakRodSpoken, caption: Fr.breakRodCaption);
    });
  }

  @override
  void dispose() {
    _busy?.cancel();
    super.dispose();
  }

  int _count(BlockKind k) => _blocks.where((b) => b.kind == k).length;

  bool get _canRegroup => _stage != _Stage.question && (_count(BlockKind.unit) >= 10 || _count(BlockKind.ten) >= 10);

  bool get _canNext => switch (_stage) {
        _Stage.rod || _Stage.flat => _broken,
        _Stage.question => _solved || _hinted,
      };

  /// Blocks stay still while a move is running, so that every piece lands.
  void _lock() {
    final d = motionDuration(context, 900);
    if (d == Duration.zero) return;
    _busy?.cancel();
    _busy = Timer(d, () => _busy = null);
  }

  void _onBlock(BoardBlock b) {
    if (_stage == _Stage.question || _busy != null) return;
    switch (b.kind) {
      case BlockKind.ten:
        _breakInto(b, BlockKind.unit, rod: true);
      case BlockKind.hundred:
        _breakInto(b, BlockKind.ten, rod: false);
      default:
        widget.controller.sfx(Sfx.tap);
    }
  }

  void _breakInto(BoardBlock b, BlockKind piece, {required bool rod}) {
    // Cubes are painted from the bottom one up, rods from the left one on.
    final order = [for (var i = 0; i < 10; i++) rod ? 9 - i : i];
    setState(() {
      _blocks = [
        for (final x in _blocks)
          if (x.id != b.id) x,
        for (final i in order) BoardBlock(_nextId++, piece, spawnFrom: b.id, spawnIndex: i),
      ];
      // "Suite" needs the block of the stage itself to be broken.
      if ((_stage == _Stage.rod && rod) || (_stage == _Stage.flat && !rod)) _broken = true;
    });
    _lock();
    widget.controller.sfx(Sfx.split);
    if (rod) {
      widget.controller.say(Fr.breakRodDone, caption: Fr.breakRodDoneCaption);
    } else {
      widget.controller.say(Fr.breakFlatDone, caption: Fr.breakFlatDoneCaption);
      widget.controller.speak(Fr.breakMoreSpoken, interrupt: false);
    }
  }

  void _regroup() {
    if (!_canRegroup || _busy != null) return;
    final units = [for (final b in _blocks) if (b.kind == BlockKind.unit) b];
    final rods = [for (final b in _blocks) if (b.kind == BlockKind.ten) b];
    final cubes = units.length >= 10;
    final taken = (cubes ? units : rods).take(10).toList();
    final ids = {for (final b in taken) b.id};
    setState(() {
      _blocks = [
        for (final x in _blocks)
          if (!ids.contains(x.id)) x,
        BoardBlock(_nextId++, cubes ? BlockKind.ten : BlockKind.hundred, absorbs: [for (final b in taken) b.id]),
      ];
    });
    _lock();
    widget.controller.sfx(Sfx.merge);
    widget.controller.say(cubes ? Fr.buildCubesMerged : Fr.buildRodsMerged,
        caption: cubes ? Fr.breakRodDoneCaption : Fr.breakFlatDoneCaption);
  }

  void _onDontKnow() {
    if (_stage != _Stage.question) {
      if (!_broken && _busy == null) {
        _onBlock(_blocks.firstWhere((b) => b.kind == (_stage == _Stage.rod ? BlockKind.ten : BlockKind.hundred)));
      }
      return;
    }
    if (_solved) return;
    setState(() => _hinted = true);
    widget.controller.speak('${praise(PraiseStrategy.tried)} ${Fr.breakQuestionHint}');
  }

  void _onChoice(int v) {
    if (_solved) return;
    if (v == 10) {
      final strategy = _hinted ? PraiseStrategy.tried : (_tried.isNotEmpty ? PraiseStrategy.retried : PraiseStrategy.broke);
      setState(() => _solved = true);
      widget.controller.sfx(Sfx.correct);
      final p = praise(strategy);
      widget.controller.speak(_hinted ? Fr.breakQuestionSolved : '$p ${Fr.breakQuestionSolved}');
    } else {
      widget.controller.sfx(Sfx.select);
      setState(() => _tried.add(v));
      widget.controller.speak(
        '${praiseGen.calmIntro()} ${Fr.breakQuestionExplanation} ${praiseGen.retryInvitation()}',
      );
    }
  }

  void _next() {
    switch (_stage) {
      case _Stage.rod:
        setState(() {
          _stage = _Stage.flat;
          _blocks = [BoardBlock(_nextId++, BlockKind.hundred)];
          _broken = false;
        });
        widget.controller.say(Fr.breakFlatSpoken, caption: Fr.breakFlatCaption);
      case _Stage.flat:
        setState(() {
          _stage = _Stage.question;
          // The question looks at one broken rod: its ten cubes.
          _blocks = [for (var i = 0; i < 10; i++) BoardBlock(_nextId++, BlockKind.unit)];
        });
        widget.controller.say(Fr.breakQuestionSpoken, caption: Fr.breakQuestionCaption);
      case _Stage.question:
        widget.controller.finish();
    }
  }

  Widget _visual() {
    return PlaceValueBoard(
      key: ValueKey('board-${_stage.name}'),
      blocks: _blocks,
      minRodRows: _stage == _Stage.flat ? 2 : 1,
      moveDuration: motionDuration(context, 650),
      counters: (h: _count(BlockKind.hundred), t: _count(BlockKind.ten), u: _count(BlockKind.unit)),
      onBlockTap: _stage == _Stage.question ? null : _onBlock,
    );
  }

  @override
  Widget build(BuildContext context) {
    final question = _stage == _Stage.question;
    return SceneLayout(
      visual: _visual(),
      controls: question
          ? ChoiceRow(
              children: [
                for (final c in _choices)
                  ChoiceButton(
                    value: c,
                    state: _tried.contains(c)
                        ? ChoiceState.dimmed
                        : (_solved && c == 10 ? ChoiceState.correct : ChoiceState.normal),
                    onTap: () => _onChoice(c),
                  ),
              ],
            )
          : SizedBox(
              height: 96,
              child: _canRegroup
                  ? Center(
                      child: BigButton(
                        key: const ValueKey('regroup'),
                        onPressed: _regroup,
                        icon: Icons.compress,
                        color: AppColors.warmSoft,
                        foreground: AppColors.ink,
                        semanticLabel: Fr.regroup,
                        label: Fr.regroup,
                      ),
                    )
                  : null,
            ),
      action: NextSlot(onPressed: _canNext ? _next : null),
    );
  }
}
