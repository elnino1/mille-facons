import 'package:flutter_test/flutter_test.dart';
import 'package:mille_facons/math/number_words.dart';

void main() {
  test('units and teens', () {
    const expected = {
      0: 'zéro', 1: 'un', 2: 'deux', 3: 'trois', 4: 'quatre', 5: 'cinq', 6: 'six',
      7: 'sept', 8: 'huit', 9: 'neuf', 10: 'dix', 11: 'onze', 12: 'douze',
      13: 'treize', 14: 'quatorze', 15: 'quinze', 16: 'seize', 17: 'dix-sept',
      18: 'dix-huit', 19: 'dix-neuf',
    };
    expected.forEach((n, w) => expect(frenchNumberWord(n), w, reason: '$n'));
  });

  test('tens and "et un"', () {
    expect(frenchNumberWord(20), 'vingt');
    expect(frenchNumberWord(21), 'vingt-et-un');
    expect(frenchNumberWord(22), 'vingt-deux');
    expect(frenchNumberWord(31), 'trente-et-un');
    expect(frenchNumberWord(41), 'quarante-et-un');
    expect(frenchNumberWord(51), 'cinquante-et-un');
    expect(frenchNumberWord(60), 'soixante');
    expect(frenchNumberWord(61), 'soixante-et-un');
    expect(frenchNumberWord(69), 'soixante-neuf');
  });

  test('seventies', () {
    expect(frenchNumberWord(70), 'soixante-dix');
    expect(frenchNumberWord(71), 'soixante-et-onze');
    expect(frenchNumberWord(72), 'soixante-douze');
    expect(frenchNumberWord(77), 'soixante-dix-sept');
    expect(frenchNumberWord(79), 'soixante-dix-neuf');
  });

  test('eighties and nineties', () {
    expect(frenchNumberWord(80), 'quatre-vingts');
    expect(frenchNumberWord(81), 'quatre-vingt-un');
    expect(frenchNumberWord(85), 'quatre-vingt-cinq');
    expect(frenchNumberWord(90), 'quatre-vingt-dix');
    expect(frenchNumberWord(91), 'quatre-vingt-onze');
    expect(frenchNumberWord(97), 'quatre-vingt-dix-sept');
    expect(frenchNumberWord(99), 'quatre-vingt-dix-neuf');
  });

  test('hundreds', () {
    expect(frenchNumberWord(100), 'cent');
    expect(frenchNumberWord(101), 'cent-un');
    expect(frenchNumberWord(121), 'cent-vingt-et-un');
    expect(frenchNumberWord(180), 'cent-quatre-vingts');
    expect(frenchNumberWord(200), 'deux-cents');
    expect(frenchNumberWord(201), 'deux-cent-un');
    expect(frenchNumberWord(280), 'deux-cent-quatre-vingts');
    expect(frenchNumberWord(371), 'trois-cent-soixante-et-onze');
    expect(frenchNumberWord(900), 'neuf-cents');
    expect(frenchNumberWord(999), 'neuf-cent-quatre-vingt-dix-neuf');
  });

  test('thousand', () => expect(frenchNumberWord(1000), 'mille'));

  test('out of range throws', () {
    expect(() => frenchNumberWord(-1), throwsRangeError);
    expect(() => frenchNumberWord(1001), throwsRangeError);
  });

  test('every number 0..1000 has a non-empty word without spaces', () {
    for (var n = 0; n <= 1000; n++) {
      final w = frenchNumberWord(n);
      expect(w, isNotEmpty);
      expect(w.contains(' '), isFalse, reason: '$n -> $w');
    }
  });

  test('spokenNumber replaces hyphens by spaces', () {
    expect(spokenNumber(71), 'soixante et onze');
  });
}
