const _small = [
  'zéro', 'un', 'deux', 'trois', 'quatre', 'cinq', 'six', 'sept', 'huit', 'neuf',
  'dix', 'onze', 'douze', 'treize', 'quatorze', 'quinze', 'seize',
];
const _tens = {2: 'vingt', 3: 'trente', 4: 'quarante', 5: 'cinquante', 6: 'soixante'};

String _below100(int n) {
  if (n <= 16) return _small[n];
  if (n < 20) return 'dix-${_small[n - 10]}';
  if (n < 70) {
    final ten = _tens[n ~/ 10]!;
    final u = n % 10;
    if (u == 0) return ten;
    if (u == 1) return '$ten-et-un';
    return '$ten-${_small[u]}';
  }
  if (n < 80) {
    if (n == 71) return 'soixante-et-onze';
    return 'soixante-${_below100(n - 60)}';
  }
  if (n == 80) return 'quatre-vingts';
  return 'quatre-vingt-${_below100(n - 80)}';
}

/// French name of [n] (0..1000), 1990 orthography (hyphens everywhere).
///
/// 21 vingt-et-un, 71 soixante-et-onze, 80 quatre-vingts, 81 quatre-vingt-un,
/// 91 quatre-vingt-onze, 200 deux-cents, 201 deux-cent-un.
String frenchNumberWord(int n) {
  if (n < 0 || n > 1000) throw RangeError.range(n, 0, 1000, 'n');
  if (n == 1000) return 'mille';
  if (n < 100) return _below100(n);
  final h = n ~/ 100;
  final r = n % 100;
  if (r == 0) return h == 1 ? 'cent' : '${_small[h]}-cents';
  final head = h == 1 ? 'cent' : '${_small[h]}-cent';
  return '$head-${_below100(r)}';
}

/// Word as it should be sent to the voice (no hyphens).
String spokenNumber(int n) => frenchNumberWord(n).replaceAll('-', ' ');
