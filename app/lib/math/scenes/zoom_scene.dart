import 'package:material_ui/material_ui.dart';

import '../../shared/audio_service.dart';
import '../../shared/ui/app_theme.dart';
import '../../shared/ui/widgets.dart';
import '../representations/base_ten_blocks.dart';
import '../texts_fr.dart';
import 'scene_base.dart';
import 'scene_layout.dart';

/// 1 cube, x10, rod, x10, flat, x10, big cube: the view zooms out at each step
/// and shows the count, the math word and the everyday word. No question.
class ZoomScene extends StatefulWidget {
  const ZoomScene({super.key, required this.controller});
  final SceneController controller;

  /// Size of a unit cube (pixels) at each step: the view zooms out.
  static const cells = [84.0, 24.0, 20.0, 15.0];

  @override
  State<ZoomScene> createState() => _ZoomSceneState();
}

class _ZoomSceneState extends State<ZoomScene> {
  /// 0..3 = the four blocks, 4 = recap.
  int _step = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.controller.setDontKnow(null);
      widget.controller.say(Fr.zoomStartSpoken, caption: Fr.zoomStartCaption);
    });
  }

  void _more() {
    widget.controller.sfx(Sfx.tap);
    if (_step >= 3) {
      setState(() => _step = 4);
      widget.controller.say(Fr.zoomRecapSpoken, caption: Fr.zoomRecapCaption);
      return;
    }
    setState(() => _step++);
    widget.controller.say(
      Fr.zoomSpoken[_step],
      caption: Fr.zoomCaptions[_step],
    );
  }

  @override
  Widget build(BuildContext context) {
    final recap = _step == 4;
    return SceneLayout(
      visual: recap ? const _Recap() : _ZoomView(step: _step),
      question: recap ? null : _Label(step: _step),
      action: SizedBox(
        height: 96,
        child: Center(
          child: recap
              ? BigButton(
                  key: const ValueKey('done'),
                  onPressed: widget.controller.finish,
                  icon: Icons.check,
                  color: AppColors.unit,
                  semanticLabel: Fr.done,
                  minSize: 88,
                )
              : BigButton(
                  key: const ValueKey('times10'),
                  onPressed: _more,
                  label: Fr.zoomTimes10,
                  color: AppColors.accent,
                  semanticLabel: 'Fois dix',
                  minSize: 88,
                ),
        ),
      ),
    );
  }
}

class _ZoomView extends StatelessWidget {
  const _ZoomView({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) {
    final target = ZoomScene.cells[step];
    return SizedBox(
      width: 380,
      height: 330,
      child: TweenAnimationBuilder<double>(
        // The cell size animates from the previous step: the view zooms out.
        key: const ValueKey('zoom'),
        tween: Tween(end: target),
        duration: motionDuration(context, 700),
        curve: Curves.easeInOut,
        builder: (context, cell, _) {
          final kind = BlockKind.values[step];
          return ClipRect(
            child: OverflowBox(
              alignment: Alignment.bottomCenter,
              minWidth: 0,
              minHeight: 0,
              maxWidth: double.infinity,
              maxHeight: double.infinity,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // A unit cube at the same scale, to feel how big the block is.
                  if (step > 0) ...[
                    BlockView(
                      BlockKind.unit,
                      cell: cell,
                      tapPadding: 0,
                      semanticLabel: 'un cube',
                    ),
                    SizedBox(width: 16 + cell * 0.4),
                  ],
                  BlockView(
                    kind,
                    key: ValueKey('zoom-block-$step'),
                    cell: cell,
                    tapPadding: 0,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: ValueKey('zoom-label-$step'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${Fr.zoomCounts[step]}',
          key: const ValueKey('zoom-count'),
          style: const TextStyle(
            fontSize: 72,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
            height: 1.05,
          ),
        ),
        Text(
          Fr.zoomWords[step],
          key: const ValueKey('zoom-word'),
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w700,
            color: BlockKind.values[step].color.withValues(alpha: 1),
            height: 1.1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          Fr.zoomEveryday[step],
          key: const ValueKey('zoom-everyday'),
          style: const TextStyle(fontSize: 26, color: AppColors.inkSoft),
        ),
      ],
    );
  }
}

class _Recap extends StatelessWidget {
  const _Recap();

  @override
  Widget build(BuildContext context) {
    const cells = [30.0, 11.0, 7.0, 4.5];
    return Column(
      key: const ValueKey('zoom-recap'),
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 4; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 110,
                  height: 74,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: BlockView(
                        BlockKind.values[i],
                        cell: cells[i],
                        tapPadding: 0,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 110,
                  child: Text(
                    '${Fr.zoomCounts[i]}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                SizedBox(
                  width: 250,
                  child: Text(
                    Fr.zoomEveryday[i],
                    style: const TextStyle(
                      fontSize: 24,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
