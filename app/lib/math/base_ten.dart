import 'dart:math';

/// Pure logic of the base-ten topic (no widgets), so it can be unit tested.

/// Hundreds, tens and units of [n] (0..999).
({int h, int t, int u}) placeDigits(int n) {
  if (n < 0 || n > 999) throw RangeError.range(n, 0, 999, 'n');
  return (h: n ~/ 100, t: (n ~/ 10) % 10, u: n % 10);
}

/// Value of h hundreds, t tens and u units.
int placeValueOf(int h, int t, int u) => h * 100 + t * 10 + u;

/// Result of [autoMerge]: the new counts and what merged.
class MergeResult {
  const MergeResult(this.h, this.t, this.u, {this.cubesMerged = false, this.rodsMerged = false});
  final int h;
  final int t;
  final int u;

  /// 10 cubes became a rod.
  final bool cubesMerged;

  /// 10 rods became a flat.
  final bool rodsMerged;

  bool get merged => cubesMerged || rodsMerged;
  int get value => placeValueOf(h, t, u);
}

/// 10 loose cubes become a rod, 10 rods become a flat. The value never changes.
MergeResult autoMerge(int h, int t, int u) {
  var cubes = false;
  var rods = false;
  while (u >= 10) {
    u -= 10;
    t++;
    cubes = true;
  }
  while (t >= 10) {
    t -= 10;
    h++;
    rods = true;
  }
  return MergeResult(h, t, u, cubesMerged: cubes, rodsMerged: rods);
}

/// Two wrong answers for "read the number": the digits in another order
/// (place confusions: 243 / 234 / 423), completed by near numbers when there
/// are not enough swaps. Distinct from [n], no leading zero, within 10..999.
List<int> readDistractors(int n, Random rng, {int count = 2}) {
  if (n < 10 || n > 999) throw RangeError.range(n, 10, 999, 'n');
  final digits = '$n'.split('');
  final swaps = <int>{};
  void permute(List<String> rest, String acc) {
    if (rest.isEmpty) {
      if (acc[0] != '0') swaps.add(int.parse(acc));
      return;
    }
    for (var i = 0; i < rest.length; i++) {
      permute([...rest]..removeAt(i), acc + rest[i]);
    }
  }

  permute(digits, '');
  swaps.remove(n);
  final result = <int>[...(swaps.toList()..shuffle(rng))].take(count).toList();
  if (result.length < count) {
    final near = <int>[
      for (final d in const [1, 10, 100]) ...[n - d, n + d],
    ].where((v) => v >= 10 && v <= 999 && v != n && !result.contains(v) && '$v'.length == '$n'.length).toList()
      ..shuffle(rng);
    for (final v in near) {
      if (result.length >= count) break;
      result.add(v);
    }
  }
  return result;
}

/// Three shuffled choices: [n] and two place-swapped distractors.
List<int> readChoices(int n, Random rng) => [n, ...readDistractors(n, rng)]..shuffle(rng);

/// One card of the "memory des amis de 10".
class MemoryCard {
  const MemoryCard({required this.id, required this.pairId, required this.value, required this.asDigit});

  /// Position-independent identity of the card.
  final int id;
  final int pairId;

  /// 1..9.
  final int value;

  /// Face shown as a digit (otherwise a dice / ten-frame pattern).
  final bool asDigit;

  @override
  String toString() => 'Card($id: $value ${asDigit ? 'digit' : 'pattern'})';
}

/// The five ways to make 10 as a pair of cards (5 + 5 is two fives).
const memoryPairs = [(1, 9), (2, 8), (3, 7), (4, 6), (5, 5)];

/// A shuffled deck of [pairs] (4 or 5) pairs, deterministic for a given [rng].
/// Each pair makes 10; the two faces of a pair differ in style when possible
/// (one digit, one pattern), except for 5 + 5 where they are random.
List<MemoryCard> buildMemoryDeck(Random rng, {int pairs = 4}) {
  final chosen = ([...memoryPairs]..shuffle(rng)).take(pairs.clamp(2, memoryPairs.length)).toList();
  final cards = <MemoryCard>[];
  for (var p = 0; p < chosen.length; p++) {
    final (a, b) = chosen[p];
    final firstDigit = rng.nextBool();
    cards.add(MemoryCard(id: cards.length, pairId: p, value: a, asDigit: firstDigit));
    cards.add(MemoryCard(id: cards.length, pairId: p, value: b, asDigit: !firstDigit));
  }
  return cards..shuffle(rng);
}

/// Do these two different cards make 10?
bool makesTen(MemoryCard a, MemoryCard b) => a.id != b.id && a.value + b.value == 10;
