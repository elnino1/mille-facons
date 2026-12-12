import 'package:material_ui/material_ui.dart';

import 'widgets.dart';

/// Makes its [children] pop in one after the other (a springy scale), laid out
/// in a centered [Wrap]. With reduced motion on, everything is shown at once.
class PopIn extends StatefulWidget {
  const PopIn({super.key, required this.children, this.spacing = 12, this.runSpacing = 12, this.stagger = 130});

  final List<Widget> children;
  final double spacing;
  final double runSpacing;

  /// Delay between two children, in milliseconds.
  final int stagger;

  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    final n = widget.children.length;
    // Zero when reduced motion is on: the controller then jumps to its end.
    _controller = AnimationController(vsync: this, duration: motionDuration(context, 600 + n * widget.stagger))
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.children.length;
    final total = 600 + n * widget.stagger;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: widget.spacing,
      runSpacing: widget.runSpacing,
      children: [
        for (var i = 0; i < n; i++)
          ScaleTransition(
            scale: CurvedAnimation(
              parent: _controller,
              curve: Interval(
                (i * widget.stagger) / total,
                (i * widget.stagger + 600) / total,
                curve: Curves.elasticOut,
              ),
            ),
            child: widget.children[i],
          ),
      ],
    );
  }
}
