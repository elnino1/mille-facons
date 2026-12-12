import 'dart:math';

/// Builds up to [count] distinct choices within [min]..[max], always including
/// [correct]. Distractors are drawn near the answer (it is a quantity sense
/// exercise, not a guessing game), then shuffled.
List<int> generateChoices(
  int correct, {
  required int min,
  required int max,
  int count = 3,
  Random? random,
}) {
  if (correct < min || correct > max) {
    throw RangeError.range(correct, min, max, 'correct');
  }
  final rng = random ?? Random();
  final result = <int>{correct};
  final near = <int>[
    for (var d = 1; d <= 3; d++) ...[correct - d, correct + d],
  ].where((v) => v >= min && v <= max).toList()
    ..shuffle(rng);
  for (final v in near) {
    if (result.length >= count) break;
    result.add(v);
  }
  final others = [for (var v = min; v <= max; v++) v]..shuffle(rng);
  for (final v in others) {
    if (result.length >= count) break;
    result.add(v);
  }
  return result.toList()..shuffle(rng);
}
