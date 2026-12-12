import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../math/texts_fr.dart';
import '../settings.dart';
import 'app_theme.dart';

const double kMinTarget = 64;

/// Duration of a non-essential animation; zero when reduced motion is on.
Duration motionDuration(BuildContext context, [int ms = 250]) {
  final reduced = context.read<SettingsStore>().value.reducedMotion;
  return reduced ? Duration.zero : Duration(milliseconds: ms);
}

/// Large rounded button, icon first, optional short label.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.onPressed,
    this.icon,
    this.child,
    this.label,
    this.color = AppColors.accent,
    this.foreground = Colors.white,
    this.minSize = 72,
    this.semanticLabel,
  });

  final VoidCallback? onPressed;
  final IconData? icon;

  /// Custom content shown instead of [icon] (e.g. a small monster).
  final Widget? child;
  final String? label;
  final Color color;
  final Color foreground;
  final double minSize;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      label: semanticLabel ?? label,
      child: Material(
        color: enabled ? color : AppColors.line,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: minSize, minHeight: minSize),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ?child,
                  if (child == null && icon != null) Icon(icon, size: 36, color: foreground),
                  if ((icon != null || child != null) && label != null) const SizedBox(width: 12),
                  if (label != null)
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(label!, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: foreground)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round icon button of at least 64 px (back, repeat...).
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.color = AppColors.accentSoft,
    this.iconColor = AppColors.ink,
    this.size = 64,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final Color color;
  final Color iconColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: color,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(width: size, height: size, child: Icon(icon, size: size * 0.5, color: iconColor)),
        ),
      ),
    );
  }
}

/// The always-visible "je ne sais pas" button. Never styled as a failure.
class DontKnowButton extends StatelessWidget {
  const DontKnowButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return BigButton(
      onPressed: onPressed,
      icon: Icons.help_outline,
      label: Fr.dontKnow,
      color: AppColors.warmSoft,
      foreground: AppColors.ink,
      semanticLabel: Fr.dontKnow,
    );
  }
}

enum ChoiceState { normal, dimmed, correct }

/// A big answer button showing a number.
class ChoiceButton extends StatelessWidget {
  const ChoiceButton({super.key, required this.value, required this.onTap, this.state = ChoiceState.normal});

  final int value;
  final VoidCallback? onTap;
  final ChoiceState state;

  @override
  Widget build(BuildContext context) {
    final dimmed = state == ChoiceState.dimmed;
    final correct = state == ChoiceState.correct;
    return Semantics(
      button: true,
      label: '$value',
      child: Material(
        color: correct ? AppColors.unit.withValues(alpha: 0.35) : (dimmed ? AppColors.line.withValues(alpha: 0.5) : Colors.white),
        borderRadius: BorderRadius.circular(28),
        elevation: dimmed ? 0 : 1,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: dimmed ? null : onTap,
          child: Container(
            constraints: const BoxConstraints(minWidth: 96, minHeight: 96),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: correct ? AppColors.unit : AppColors.line, width: 2),
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                '$value',
                style: TextStyle(
                  fontSize: 52,
                  fontWeight: FontWeight.w600,
                  color: dimmed ? AppColors.inkSoft.withValues(alpha: 0.5) : AppColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Wraps [child] so that it only triggers [onCompleted] after a long press,
/// with a ring that fills while the finger stays down.
class LongPressGate extends StatefulWidget {
  const LongPressGate({
    super.key,
    required this.child,
    required this.onCompleted,
    this.duration = const Duration(milliseconds: 1500),
    this.size = 64,
  });

  final Widget child;
  final VoidCallback onCompleted;
  final Duration duration;
  final double size;

  @override
  State<LongPressGate> createState() => _LongPressGateState();
}

class _LongPressGateState extends State<LongPressGate> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: widget.duration)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onCompleted();
        _controller.value = 0;
      }
    });

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _release() {
    if (_controller.status != AnimationStatus.completed) _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Réglages, appui long',
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _controller.forward(),
        onPointerUp: (_) => _release(),
        onPointerCancel: (_) => _release(),
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) => CustomPaint(
              foregroundPainter: _RingPainter(_controller.value),
              child: Center(child: child),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width / 2 - 4);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}
