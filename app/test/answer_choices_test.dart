import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mille_facons/math/answer_choices.dart';
import 'package:mille_facons/math/decomposition.dart';

void main() {
  test('choices contain the answer, are distinct and in range', () {
    final rng = Random(42);
    for (var min = 0; min <= 3; min++) {
      for (var max = 10; max <= 12; max++) {
        for (var correct = min; correct <= max; correct++) {
          for (var i = 0; i < 5; i++) {
            final c = generateChoices(correct, min: min, max: max, random: rng);
            expect(c, contains(correct));
            expect(c.toSet().length, c.length);
            expect(c.length, 3);
            expect(c.every((v) => v >= min && v <= max), isTrue);
          }
        }
      }
    }
  });

  test('distractors stay close to the answer', () {
    final rng = Random(3);
    for (var i = 0; i < 50; i++) {
      final c = generateChoices(6, min: 1, max: 10, random: rng);
      expect(c.every((v) => (v - 6).abs() <= 3), isTrue, reason: '$c');
    }
  });

  test('small ranges return fewer choices', () {
    final c = generateChoices(1, min: 1, max: 2);
    expect(c.toSet(), {1, 2});
  });

  test('answer outside the range throws', () {
    expect(() => generateChoices(11, min: 1, max: 10), throwsRangeError);
  });

  test('decomposition adds up and matches the dice patterns', () {
    for (var n = 1; n <= 10; n++) {
      final (a, b) = decompose(n);
      expect(a + b, n);
    }
    expect(decompose(4), (2, 2));
    expect(decompose(7), (5, 2));
    expect(decompositionSpoken(4), 'quatre, c\'est deux et deux');
  });
}
