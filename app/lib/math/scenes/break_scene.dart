import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../shared/praise.dart';
import '../../shared/ui/app_theme.dart';
import '../../shared/ui/widgets.dart';
import '../representations/base_ten_blocks.dart';
import '../texts_fr.dart';
import 'scene_base.dart';
import 'scene_layout.dart';

enum _Stage { rod, flat, question }

/// A rod breaks into 10 cubes (and regroups); then a flat breaks into 10 rods.
/// "Une dizaine, c'est dix unités. C'est pareil." Ends with a short question.
class BreakScene extends StatefulWidget {
  const BreakScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  @override
  State<BreakScene> createState() => _BreakSceneState();
}

class _BreakSceneState extends State<BreakScene> with SceneHelpers {
  _Stage _stage = _Stage.rod;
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

  bool get _canNext => switch (_stage) {
        _Stage.rod || _Stage.flat => _broken,
        _Stage.question => _solved || _hinted,
      };

  void _break() {
    if (_broken || _stage == _Stage.question) return;
    setState(() => _broken = true);
    if (_stage == _Stage.rod) {
      widget.controller.say(Fr.breakRodDone, caption: Fr.breakRodDoneCaption);
    } else {
      widget.controller.say(Fr.breakFlatDone, caption: Fr.breakFlatDoneCaption);
    }
  }

  void _regroup() {
    if (!_broken || _stage == _Stage.question) return;
    setState(() => _broken = false);
    widget.controller.speak(_stage == _Stage.rod ? Fr.breakRodSpoken : Fr.breakFlatSpoken);
  }

  void _onDontKnow() {
    if (_stage != _Stage.question) {
      _break();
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
      final p = praise(strategy);
      widget.controller.speak(_hinted ? Fr.breakQuestionSolved : '$p ${Fr.breakQuestionSolved}');
    } else {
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
          _broken = false;
        });
        widget.controller.say(Fr.breakFlatSpoken, caption: Fr.breakFlatCaption);
      case _Stage.flat:
        setState(() {
          _stage = _Stage.question;
          _broken = true;
        });
        widget.controller.say(Fr.breakQuestionSpoken, caption: Fr.breakQuestionCaption);
      case _Stage.question:
        widget.controller.finish();
    }
  }

  Widget _visual() {
    final isRod = _stage != _Stage.flat;
    final big = isRod ? BlockKind.ten : BlockKind.hundred;
    final small = isRod ? BlockKind.unit : BlockKind.ten;
    final cell = isRod ? 18.0 : 15.0;
    final Widget content;
    if (!_broken) {
      content = BlockView(
        big,
        key: ValueKey('big-${_stage.name}'),
        cell: cell,
        tapPadding: 12,
        onTap: _break,
        highlight: false,
        semanticLabel: isRod ? 'barre' : 'plaque',
      );
    } else {
      content = Row(
        key: ValueKey('pieces-${_stage.name}'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 10; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: BlockView(small, cell: isRod ? cell : cell * 0.9, tapPadding: 0),
            ),
        ],
      );
    }
    return SizedBox(
      width: 440,
      height: isRod ? 220 : 200,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: AnimatedSwitcher(
          duration: motionDuration(context, 300),
          transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: FadeTransition(opacity: anim, child: child)),
          child: content,
        ),
      ),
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
              child: _broken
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
