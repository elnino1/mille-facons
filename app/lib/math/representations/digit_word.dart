import 'package:material_ui/material_ui.dart';

import '../../shared/ui/app_theme.dart';
import '../number_words.dart';

/// Big digit(s) colored by place value (units green, tens blue, hundreds red),
/// each with a small shape under it (circle, rod, square), then the French word.
class DigitWord extends StatelessWidget {
  const DigitWord({super.key, required this.value, this.digitSize = 96, this.showWord = true});

  final int value;
  final double digitSize;
  final bool showWord;

  @override
  Widget build(BuildContext context) {
    final digits = '$value'.split('');
    return Semantics(
      label: '$value, ${frenchNumberWord(value)}',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < digits.length; i++)
                _digit(digits[i], digits.length - 1 - i),
            ],
          ),
          if (showWord)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                frenchNumberWord(value),
                style: TextStyle(fontSize: digitSize * 0.36, color: AppColors.ink),
              ),
            ),
        ],
      ),
    );
  }

  Widget _digit(String d, int place) {
    final color = AppColors.placeValue(place);
    final marker = switch (place) {
      0 => Container(width: 16, height: 16, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      1 => Container(
          width: 12,
          height: 34,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
        ),
      _ => Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
        ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(d, style: TextStyle(fontSize: digitSize, fontWeight: FontWeight.w700, color: color, height: 1.05)),
          SizedBox(height: 36, child: Center(child: marker)),
        ],
      ),
    );
  }
}
