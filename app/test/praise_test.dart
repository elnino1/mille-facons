import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mille_facons/shared/praise.dart';

void main() {
  test('name is inserted', () {
    expect(PraiseGenerator.fill('Bravo <name>, tu as compté à partir de {n} !', name: 'Sam', args: {'n': 'cinq'}),
        'Bravo Sam, tu as compté à partir de cinq !');
  });

  test('name is dropped cleanly when empty', () {
    expect(PraiseGenerator.fill('Bravo <name>, tu as vu {n} !', name: '', args: {'n': 'sept'}), 'Bravo, tu as vu sept !');
    expect(PraiseGenerator.fill("C'est ça, <name> !"), "C'est ça !");
    expect(PraiseGenerator.fill('Super <name> !', name: '  '), 'Super !');
  });

  test('every template renders without leftovers, with and without a name', () {
    final args = {'n': 'trois', 'total': 'six', 'a': 'sept', 'b': 'trois'};
    PraiseGenerator.templates.forEach((strategy, list) {
      for (final t in list) {
        for (final name in ['Sam', null]) {
          final text = PraiseGenerator.fill(t, name: name, args: args);
          expect(text.contains('<'), isFalse, reason: text);
          expect(text.contains('{'), isFalse, reason: text);
          expect(text.contains(' ,'), isFalse, reason: text);
          expect(text.contains('  '), isFalse, reason: text);
        }
      }
    });
  });

  test('no judgement words anywhere', () {
    final all = [
      for (final l in PraiseGenerator.templates.values) ...l,
      ...PraiseGenerator.calmIntros,
      ...PraiseGenerator.retryInvitations,
    ];
    final forbidden = RegExp(r'\b(non|faux|erreur|perdu|raté|mauvais|nul)\b', caseSensitive: false);
    for (final t in all) {
      expect(forbidden.hasMatch(t), isFalse, reason: t);
    }
  });

  test('counting-on praise is specific and varied', () {
    final gen = PraiseGenerator(Random(1));
    final seen = <String>{};
    for (var i = 0; i < 40; i++) {
      final p = gen.praise(PraiseStrategy.countedOn, name: 'Sam', args: {'n': 'cinq'});
      expect(p, contains('Sam'));
      expect(p, contains('cinq'));
      seen.add(p);
    }
    expect(seen.length, greaterThan(1));
  });
}
