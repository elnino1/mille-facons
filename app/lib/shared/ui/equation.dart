import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// A number inside an [Equation], optionally on a colored chip.
class EqNum {
  const EqNum(this.value, {this.chip});
  final int value;
  final Color? chip;
}

/// A math sentence such as `5 + ? = 10`, shown the same way everywhere.
///
/// [terms] mixes: `int` (a number), [EqNum] (a number on a colored chip),
/// `String` (an operator or a word such as `+`, `=`, `et`) and `null` (the
/// unknown, drawn as a "?" in a soft violet rounded box, never red).
/// Numbers are large and sit in slots of a minimum width so the sentence does
/// not jump around when a digit changes; operators are lighter and spaced.
class Equation extends StatelessWidget {
  const Equation(this.terms, {super.key, this.size = 52});

  final List<Object?> terms;

  /// Font size of the numbers.
  final double size;

  /// Plain text version, e.g. `5 + ? = 10` (used by tests and semantics).
  String get plain => terms.map(_plainTerm).join(' ');

  static String _plainTerm(Object? t) => switch (t) {
        null => '?',
        int n => '$n',
        EqNum n => '${n.value}',
        _ => '$t',
      };

  static String _spokenTerm(Object? t) => switch (t) {
        null => 'combien',
        '+' => 'plus',
        '-' || '−' => 'moins',
        '=' => 'égale',
        _ => _plainTerm(t),
      };

  @override
  Widget build(BuildContext context) {
    final gap = size * 0.34;
    final children = <Widget>[];
    for (var i = 0; i < terms.length; i++) {
      if (i > 0) children.add(SizedBox(width: gap));
      children.add(_term(terms[i]));
    }
    return Semantics(
      label: terms.map(_spokenTerm).join(' '),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: children,
        ),
      ),
    );
  }

  Widget _term(Object? t) {
    if (t == null) return _unknown();
    if (t is int) return _number(t, null);
    if (t is EqNum) return _number(t.value, t.chip);
    return Text(
      '$t',
      style: TextStyle(
        fontSize: size * (t == 'et' ? 0.6 : 0.8),
        fontWeight: FontWeight.w600,
        color: AppColors.inkSoft,
        height: 1.1,
      ),
    );
  }

  Widget _number(int n, Color? chip) {
    final text = Text(
      '$n',
      style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.1),
    );
    if (chip != null) {
      return Container(
        constraints: BoxConstraints(minWidth: size * 1.4),
        padding: EdgeInsets.symmetric(horizontal: size * 0.25, vertical: size * 0.08),
        decoration: BoxDecoration(color: chip, borderRadius: BorderRadius.circular(size * 0.3)),
        alignment: Alignment.center,
        child: text,
      );
    }
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: size * 0.62),
      child: Center(widthFactor: 1, child: text),
    );
  }

  Widget _unknown() => Container(
        key: const ValueKey('equation-unknown'),
        width: size * 1.1,
        height: size * 1.2,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.questionSoft,
          borderRadius: BorderRadius.circular(size * 0.32),
          border: Border.all(color: AppColors.question.withValues(alpha: 0.45), width: 2),
        ),
        child: Text(
          '?',
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: AppColors.question, height: 1.1),
        ),
      );
}
