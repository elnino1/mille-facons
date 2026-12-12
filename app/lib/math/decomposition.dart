import 'number_words.dart';

/// Natural split of 1..20 (11..20 are "10 et n") into two groups, matching the dice patterns
/// (4 = 2 + 2, 6 = 3 + 3, 7 = 5 + 2...).
(int, int) decompose(int n) {
  switch (n) {
    case 0:
      return (0, 0);
    case 1:
      return (1, 0);
    case 2:
      return (1, 1);
    case 3:
      return (2, 1);
    case 4:
      return (2, 2);
    case 5:
      return (3, 2);
    case 6:
      return (3, 3);
    default:
      return n > 10 ? (10, n - 10) : (5, n - 5);
  }
}

/// "4 = 2 et 2" in spoken words.
String decompositionSpoken(int n) {
  final (a, b) = decompose(n);
  if (b == 0) return spokenNumber(n);
  return '${spokenNumber(n)}, c\'est ${spokenNumber(a)} et ${spokenNumber(b)}';
}
