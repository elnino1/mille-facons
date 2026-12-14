import 'package:material_ui/material_ui.dart';

import '../../shared/audio_service.dart';
import '../../shared/ui/app_theme.dart';
import '../../shared/ui/widgets.dart';
import '../decomposition.dart';
import '../number_words.dart';
import '../representations/dice_pattern.dart';
import '../representations/digit_word.dart';
import '../representations/hands_view.dart';
import '../representations/ten_frame.dart';
import '../texts_fr.dart';
import '../../shared/ui/equation.dart';
import 'scene_base.dart';
import 'scene_layout.dart';

/// One number (0..20) shown at once as dice pattern, ten-frame, hands, digit
/// and word. Above 10 the dice card becomes "10 + n", the ten-frame card two
/// frames (10 et n) and the hands stay at 10 fingers with a "+ n" badge. "+" and "-" update all representations and the voice.
class LinkedViewScene extends StatefulWidget {
  const LinkedViewScene({super.key, required this.controller});
  final SceneController controller;

  @override
  State<LinkedViewScene> createState() => _LinkedViewSceneState();
}

class _LinkedViewSceneState extends State<LinkedViewScene> {
  int _value = 3;
  int _changes = 0;

  static const _minChanges = 4;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.controller.setDontKnow(null);
      widget.controller.say(Fr.linkedSpoken, caption: Fr.linkedCaption);
    });
  }

  void _change(int delta) {
    final next = (_value + delta).clamp(0, 20);
    if (next == _value) return;
    setState(() {
      _value = next;
      _changes++;
    });
    widget.controller.sfx(Sfx.tap);
    widget.controller.speak(next > 10 ? decompositionSpoken(next) : spokenNumber(next));
  }

  Widget _card(Widget child) => Container(
        width: 400,
        height: 230,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.line, width: 2),
        ),
        child: child,
      );

  Widget _tenPlus() => Equation(
        [EqNum(10, chip: AppColors.unit.withValues(alpha: 0.35)), '+', EqNum(_value - 10, chip: AppColors.warm.withValues(alpha: 0.4))],
        key: const ValueKey('ten-plus'),
        size: 52,
      );

  Widget _tenFingers() => Column(
        key: const ValueKey('ten-fingers'),
        mainAxisSize: MainAxisSize.min,
        children: [
          HandsView.value(10, width: 280),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(color: AppColors.warmSoft, borderRadius: BorderRadius.circular(16)),
            child: Text('10 doigts + ${_value - 10}',
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.ink)),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return SceneLayout(
      visual: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _card(_value > 10 ? _tenPlus() : DicePattern(value: _value, size: 150)),
              const SizedBox(width: 20),
              _card(_value > 10 ? DoubleTenFrame(value: _value, width: 190) : TenFrame.sequential(_value, width: 320)),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _card(_value > 10 ? _tenFingers() : HandsView.value(_value, width: 330)),
              const SizedBox(width: 20),
              _card(DigitWord(value: _value, digitSize: 90)),
            ],
          ),
        ],
      ),
      controls: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            BigButton(
              key: const ValueKey('minus'),
              onPressed: _value > 0 ? () => _change(-1) : null,
              icon: Icons.remove,
              semanticLabel: Fr.minus,
              minSize: 88,
            ),
            const SizedBox(width: 32),
            BigButton(
              key: const ValueKey('plus'),
              onPressed: _value < 20 ? () => _change(1) : null,
              icon: Icons.add,
              semanticLabel: Fr.plus,
              minSize: 88,
            ),
          ],
        ),
      ),
      action: SizedBox(
        height: 88,
        child: _changes >= _minChanges
            ? Center(
                child: BigButton(
                  key: const ValueKey('done'),
                  onPressed: widget.controller.finish,
                  icon: Icons.check,
                  color: AppColors.unit,
                  semanticLabel: Fr.done,
                  minSize: 88,
                ),
              )
            : null,
      ),
    );
  }
}
