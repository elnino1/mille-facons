import 'package:material_ui/material_ui.dart';

import '../../shared/ui/app_theme.dart';

/// A tappable token. [label] (a small number) is shown once it is counted.
class CounterToken extends StatelessWidget {
  const CounterToken({
    super.key,
    this.label,
    this.onTap,
    this.size = 72,
    this.color = AppColors.unit,
    this.selected = false,
  });

  final String? label;
  final VoidCallback? onTap;
  final double size;
  final Color color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: label ?? 'jeton',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: size < 64 ? 64 : size,
          height: size < 64 ? 64 : size,
          child: Center(
            child: Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? color : color.withValues(alpha: 0.45),
                border: Border.all(color: color, width: 3),
              ),
              child: label == null
                  ? null
                  : Text(label!, style: TextStyle(fontSize: size * 0.45, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ),
        ),
      ),
    );
  }
}

/// A closed box labelled with the number of counters inside.
class NumberBox extends StatelessWidget {
  const NumberBox({super.key, required this.value, this.size = 130});
  final int value;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Boîte fermée avec $value',
      child: SizedBox(
        width: size,
        height: size * 0.9,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: size * 0.18,
              bottom: 0,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.warmSoft,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.warm, width: 3),
                ),
                child: Text('$value',
                    style: TextStyle(fontSize: size * 0.42, fontWeight: FontWeight.w700, color: AppColors.ink)),
              ),
            ),
            Positioned(
              left: -4,
              right: -4,
              top: 0,
              height: size * 0.26,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.warm,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
