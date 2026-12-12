import 'package:material_ui/material_ui.dart';

import '../../shared/ui/app_theme.dart';
import '../../shared/ui/responsive.dart';
import '../../shared/ui/widgets.dart';
import '../texts_fr.dart';

/// Responsive layout shared by every scene.
///
/// - [visual]: the representation (hands, frame, patterns...).
/// - [question]: the math sentence or any short prompt tied to it.
/// - [controls]: answer buttons or other controls.
/// - [action]: the "next" / "done" button.
///
/// Stacked: progress, then visual with the question under it, then controls
/// and action. Two columns: visual on the left; question, controls and action
/// on the right.
class SceneLayout extends StatelessWidget {
  const SceneLayout({
    super.key,
    this.progress,
    required this.visual,
    this.question,
    this.controls,
    this.action,
  });

  final Widget? progress;
  final Widget visual;
  final Widget? question;
  final Widget? controls;
  final Widget? action;

  static const twoColumnsKey = ValueKey('scene-two-columns');
  static const stackedKey = ValueKey('scene-stacked');

  @override
  Widget build(BuildContext context) {
    final wide = useTwoColumns(context);
    return Column(
      key: wide ? twoColumnsKey : stackedKey,
      children: [
        ?progress,
        Expanded(child: wide ? _twoColumns() : _stacked()),
        if (!wide) ...[
          ?controls,
          ?action,
        ],
      ],
    );
  }

  Widget _stacked() => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              visual,
              if (question != null) ...[const SizedBox(height: 20), question!],
            ],
          ),
        ),
      );

  Widget _twoColumns() => Row(
        children: [
          Expanded(
            flex: 11,
            child: Center(
              child: FittedBox(fit: BoxFit.scaleDown, child: Padding(padding: const EdgeInsets.all(12), child: visual)),
            ),
          ),
          Expanded(
            flex: 9,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (question != null) ...[question!, const SizedBox(height: 28)],
                    if (controls != null) ...[controls!, const SizedBox(height: 20)],
                    ?action,
                  ],
                ),
              ),
            ),
          ),
        ],
      );
}

/// Dots showing the position in a scene.
class ProgressDots extends StatelessWidget {
  const ProgressDots({super.key, required this.total, required this.current});
  final int total;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < total; i++)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 5),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i <= current ? AppColors.accent : AppColors.line,
              ),
            ),
        ],
      ),
    );
  }
}

/// Row of answer buttons.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Wrap(alignment: WrapAlignment.center, spacing: 20, runSpacing: 12, children: children),
      );
}

/// The "suite" button, in a slot of fixed height so nothing jumps when it
/// appears. Pass `null` for [onPressed] to keep the slot empty.
class NextSlot extends StatelessWidget {
  const NextSlot({super.key, required this.onPressed, this.height = 88});
  final VoidCallback? onPressed;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: onPressed == null
            ? null
            : Center(
                child: BigButton(
                  key: const ValueKey('next'),
                  onPressed: onPressed,
                  icon: Icons.arrow_forward,
                  semanticLabel: Fr.next,
                ),
              ),
      );
}
