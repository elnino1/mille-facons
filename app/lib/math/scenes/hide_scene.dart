import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../shared/praise.dart';
import '../../shared/rewards.dart';
import '../../shared/monster_painter.dart';
import '../../shared/ui/equation.dart';
import '../../shared/ui/widgets.dart';
import '../number_words.dart';
import '../representations/ten_frame.dart';
import '../texts_fr.dart';
import 'scene_base.dart';

/// 10 counters in a ten-frame; the monster pulls a blanket over some of them.
/// "Choisis combien de jetons sont cachés." Then the blanket lifts.
class HideScene extends StatelessWidget {
  const HideScene({super.key, required this.controller, this.random});
  final SceneController controller;
  final Random? random;

  /// Number of hidden counters per round: 3 first, then four others.
  static List<int> plan(Random rng) => [3, ...([1, 2, 4, 5, 6, 7, 8, 9]..shuffle(rng)).take(4)];

  @override
  Widget build(BuildContext context) {
    final rng = random ?? Random();
    return QuizScene(
      controller: controller,
      rounds: [
        for (final hidden in plan(rng))
          () {
            final visible = 10 - hidden;
            return QuizRound(
              answer: hidden,
              min: 1,
              max: 9,
              prompt: Fr.hideCaption,
              spokenPrompt: Fr.hideSpoken(visible),
              visual: (context, phase) => _HideVisual(visible: visible, lifted: phase == QuizPhase.solved || phase == QuizPhase.hint),
              question: (context, phase) => Equation(
                [visible, '+', (phase == QuizPhase.solved || phase == QuizPhase.hint) ? hidden : null, '=', 10],
                key: const ValueKey('equation'),
              ),
              explanation: Fr.hideExplanation(visible),
              hintSpeech: Fr.hideHint(visible),
              strategy: PraiseStrategy.hid,
              praiseArgs: {'a': spokenNumber(visible), 'b': spokenNumber(hidden)},
              solvedExtra: Fr.hideSolved(visible),
            );
          }(),
      ],
    );
  }
}

class _HideVisual extends StatelessWidget {
  const _HideVisual({required this.visible, required this.lifted});
  final int visible;
  final bool lifted;

  static const frameWidth = 380.0;

  @override
  Widget build(BuildContext context) {
    final monster = context.read<RewardsStore>().monster.copyWith(clearAccessory: true);
    final cell = frameWidth / 5;
    final duration = motionDuration(context, 600);
    return SizedBox(
      width: frameWidth + 110,
      height: cell * 2 + 24,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: 12,
            child: TenFrame(
              filled: {for (var i = 0; i < visible; i++) i},
              accent: {for (var i = visible; i < 10; i++) i},
              width: frameWidth,
            ),
          ),
          Positioned(
            left: 0,
            top: 12,
            width: frameWidth,
            height: cell * 2,
            child: IgnorePointer(
              child: TweenAnimationBuilder<double>(
                // 0 = covering the hidden cells, 1 = lifted away.
                tween: Tween(end: lifted ? 1 : 0),
                duration: duration,
                curve: Curves.easeInOut,
                builder: (context, t, child) => Opacity(
                  opacity: (1 - t).clamp(0.0, 1.0),
                  child: Transform.translate(offset: Offset(0, -46 * t), child: child),
                ),
                child: CustomPaint(
                  key: const ValueKey('blanket'),
                  painter: _BlanketPainter(visible, cell),
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: MonsterView(config: monster, size: 100),
          ),
        ],
      ),
    );
  }
}

class _BlanketPainter extends CustomPainter {
  _BlanketPainter(this.visible, this.cell);
  final int visible;
  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    var path = Path();
    for (var i = visible; i < 10; i++) {
      final r = Rect.fromLTWH((i % 5) * cell, (i ~/ 5) * cell, cell, cell).inflate(1);
      path = Path.combine(PathOperation.union, path, Path()..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(14))));
    }
    canvas.drawShadow(path, const Color(0x55000000), 4, false);
    canvas.drawPath(path, Paint()..color = const Color(0xFFB9A4DE));
    canvas.save();
    canvas.clipPath(path);
    final dots = Paint()..color = Colors.white.withValues(alpha: 0.35);
    for (var i = visible; i < 10; i++) {
      final c = Offset((i % 5) * cell + cell / 2, (i ~/ 5) * cell + cell / 2);
      canvas.drawCircle(c, cell * 0.12, dots);
    }
    canvas.restore();
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF8E78C4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_BlanketPainter old) => old.visible != visible || old.cell != cell;
}
