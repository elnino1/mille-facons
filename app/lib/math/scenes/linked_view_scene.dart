import 'package:material_ui/material_ui.dart';

import '../../shared/ui/app_theme.dart';
import '../../shared/ui/widgets.dart';
import '../number_words.dart';
import '../representations/dice_pattern.dart';
import '../representations/digit_word.dart';
import '../representations/hands_view.dart';
import '../representations/ten_frame.dart';
import 'scene_base.dart';

/// One number (0..10) shown at once as dice pattern, ten-frame, hands, digit
/// and word. "+" and "-" update all representations and the voice.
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
      widget.controller.say('Appuie sur plus ou sur moins. Regarde : le nombre change partout.');
    });
  }

  void _change(int delta) {
    final next = (_value + delta).clamp(0, 10);
    if (next == _value) return;
    setState(() {
      _value = next;
      _changes++;
    });
    widget.controller.speak(spokenNumber(next));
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

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _card(DicePattern(value: _value, size: 150)),
                      const SizedBox(width: 20),
                      _card(TenFrame.sequential(_value, width: 320)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _card(HandsView.value(_value, width: 330)),
                      const SizedBox(width: 20),
                      _card(DigitWord(value: _value, digitSize: 90)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              BigButton(
                key: const ValueKey('minus'),
                onPressed: _value > 0 ? () => _change(-1) : null,
                icon: Icons.remove,
                semanticLabel: 'Moins',
                minSize: 88,
              ),
              const SizedBox(width: 32),
              BigButton(
                key: const ValueKey('plus'),
                onPressed: _value < 10 ? () => _change(1) : null,
                icon: Icons.add,
                semanticLabel: 'Plus',
                minSize: 88,
              ),
              if (_changes >= _minChanges) ...[
                const SizedBox(width: 48),
                BigButton(
                  key: const ValueKey('done'),
                  onPressed: widget.controller.finish,
                  icon: Icons.check,
                  color: AppColors.unit,
                  semanticLabel: 'Terminé',
                  minSize: 88,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
