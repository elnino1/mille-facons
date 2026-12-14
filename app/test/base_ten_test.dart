import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mille_facons/math/base_ten.dart';
import 'package:mille_facons/math/scenes/read_number_scene.dart';
import 'package:mille_facons/math/topics.dart';
import 'package:mille_facons/shared/monster.dart';
import 'package:mille_facons/shared/rewards.dart';

void main() {
  group('block decomposition', () {
    test('hundreds, tens, units including zeros', () {
      expect(placeDigits(243), (h: 2, t: 4, u: 3));
      expect(placeDigits(305), (h: 3, t: 0, u: 5));
      expect(placeDigits(340), (h: 3, t: 4, u: 0));
      expect(placeDigits(7), (h: 0, t: 0, u: 7));
      expect(placeDigits(0), (h: 0, t: 0, u: 0));
      expect(placeDigits(999), (h: 9, t: 9, u: 9));
      expect(() => placeDigits(1000), throwsRangeError);
      expect(() => placeDigits(-1), throwsRangeError);
    });

    test('decomposition and recomposition agree for every number', () {
      for (var n = 0; n <= 999; n++) {
        final d = placeDigits(n);
        expect(placeValueOf(d.h, d.t, d.u), n);
      }
    });
  });

  group('auto merge', () {
    test('10 cubes become a rod, 10 rods a flat; value never changes', () {
      var r = autoMerge(0, 0, 10);
      expect((r.h, r.t, r.u, r.cubesMerged, r.rodsMerged), (0, 1, 0, true, false));
      r = autoMerge(0, 9, 10);
      expect((r.h, r.t, r.u), (1, 0, 0));
      expect(r.cubesMerged && r.rodsMerged, isTrue);
      r = autoMerge(2, 10, 3);
      expect((r.h, r.t, r.u, r.cubesMerged, r.rodsMerged), (3, 0, 3, false, true));
      r = autoMerge(1, 2, 3);
      expect(r.merged, isFalse);
      for (var u = 0; u < 40; u++) {
        for (var t = 0; t < 14; t++) {
          expect(autoMerge(1, t, u).value, placeValueOf(1, t, u));
          expect(autoMerge(1, t, u).u, lessThan(10));
          expect(autoMerge(1, t, u).t, lessThan(10));
        }
      }
    });
  });

  group('read the number distractors', () {
    test('distinct, correct included, place swaps, no leading zero, in range', () {
      final rng = Random(3);
      for (var n = 10; n <= 999; n++) {
        final choices = readChoices(n, rng);
        expect(choices.length, 3, reason: '$n');
        expect(choices.toSet().length, 3, reason: '$n');
        expect(choices, contains(n));
        for (final c in choices) {
          expect(c, inInclusiveRange(10, 999), reason: '$n -> $c');
          expect('$c'.startsWith('0'), isFalse);
          expect('$c'.length, '$n'.length, reason: '$n -> $c');
        }
      }
    });

    test('distractors are place swaps when there are enough', () {
      for (final n in [243, 123, 34, 305, 87]) {
        final sorted = ('$n'.split('')..sort()).join();
        final d = readDistractors(n, Random(1));
        final swaps = d.where((v) => ('$v'.split('')..sort()).join() == sorted).length;
        expect(swaps, greaterThanOrEqualTo(n < 100 || n == 305 ? 1 : 2), reason: '$n -> $d');
      }
      expect(readDistractors(243, Random(2)).toSet(), isNot(contains(243)));
    });

    test('scene plan: 5 numbers, 2-digit then 3-digit, one in 70..99, one with a zero', () {
      for (var seed = 0; seed < 30; seed++) {
        final plan = ReadNumberScene.plan(Random(seed));
        expect(plan.length, 5);
        expect(plan.first, lessThan(100));
        expect(plan.where((n) => n >= 70 && n <= 99), isNotEmpty);
        expect(plan.where((n) => n >= 100 && '$n'.contains('0')), isNotEmpty);
        expect(plan.toSet().length, 5);
      }
    });
  });

  group('memory deck', () {
    test('every pair sums to 10, 5 + 5 is two fives', () {
      for (var seed = 0; seed < 50; seed++) {
        for (final pairs in [4, 5]) {
          final deck = buildMemoryDeck(Random(seed), pairs: pairs);
          expect(deck.length, pairs * 2);
          final byPair = <int, List<MemoryCard>>{};
          for (final c in deck) {
            byPair.putIfAbsent(c.pairId, () => []).add(c);
            expect(c.value, inInclusiveRange(1, 9));
          }
          expect(byPair.length, pairs);
          for (final cards in byPair.values) {
            expect(cards.length, 2);
            expect(cards[0].value + cards[1].value, 10);
            expect(makesTen(cards[0], cards[1]), isTrue);
            expect(cards[0].asDigit, isNot(cards[1].asDigit));
          }
          expect({for (final c in deck) c.id}.length, deck.length);
        }
      }
      final five = buildMemoryDeck(Random(1), pairs: 5);
      expect(five.where((c) => c.value == 5).length, 2);
    });

    test('shuffled deterministically with a seed', () {
      final a = buildMemoryDeck(Random(7));
      final b = buildMemoryDeck(Random(7));
      expect([for (final c in a) '${c.id}:${c.value}:${c.asDigit}'], [for (final c in b) '${c.id}:${c.value}:${c.asDigit}']);
      final other = buildMemoryDeck(Random(8));
      expect([for (final c in a) c.value], isNot([for (final c in other) c.value]));
    });

    test('a card does not make ten with itself', () {
      final deck = buildMemoryDeck(Random(1), pairs: 5);
      final five = deck.firstWhere((c) => c.value == 5);
      expect(makesTen(five, five), isFalse);
    });
  });

  group('aquatic monster', () {
    test('serialization round trip and tolerant parsing', () {
      const m = MonsterConfig(family: MonsterFamily.aquatique, colorIndex: 1, eyes: 3, fur: Fur.short, accessory: Accessory.buoy);
      expect(MonsterConfig.fromJson(m.toJson()), m);
      expect(m.toJson()['family'], 'aquatique');
      for (final a in Accessory.values) {
        expect(MonsterConfig.fromJson(MonsterConfig(accessory: a).toJson()).accessory, a);
      }
      expect(MonsterFamily.aquatique.spoken, 'le monstre aquatique');
    });

    test('progress keeps the aquatic family once unlocked', () {
      var p = const Progress();
      (p, _) = p.complete(topicId: 'basedix', sceneId: 'pack', accessory: Accessory.buoy, topicFamily: MonsterFamily.aquatique);
      expect(p.unlockedFamilies, contains(MonsterFamily.aquatique));
      final back = Progress.fromJson(p.toJson());
      expect(back.unlockedFamilies, contains(MonsterFamily.aquatique));
      expect(back.accessories, {Accessory.buoy});
    });
  });

  group('topic registration', () {
    test('base-ten topic comes after bonds to 10 and unlocks the water monster', () {
      final ids = [for (final t in topics) t.id];
      expect(ids, ['quantites', 'complements', 'basedix']);
      final t = topics[2];
      expect(t.title, 'Unités, dizaines, centaines');
      expect(t.unlocks, MonsterFamily.aquatique);
      expect([for (final s in t.scenes) s.id], ['pack', 'break', 'zoom', 'unit', 'read', 'build']);
    });

    test('bonds to 10 keeps its three scenes first, then the four new ones', () {
      expect([for (final s in topics[1].scenes) s.id], ['frame', 'hands', 'friends', 'hide', 'jump', 'memory', 'hundred']);
    });

    test('every scene earns a distinct accessory', () {
      final rewards = [for (final t in topics) for (final s in t.scenes) s.reward];
      expect(rewards.toSet().length, rewards.length);
    });

    test('finishing the first scene unlocks aquatique, once', () {
      var p = const Progress();
      CompletionResult r;
      (p, r) = p.complete(
          topicId: 'basedix', sceneId: 'pack', accessory: topics[2].scenes[0].reward, topicFamily: topics[2].unlocks);
      expect(r.newFamily, MonsterFamily.aquatique);
      (p, r) = p.complete(
          topicId: 'basedix', sceneId: 'break', accessory: topics[2].scenes[1].reward, topicFamily: topics[2].unlocks);
      expect(r.newFamily, isNull);
      expect(r.newAccessory, topics[2].scenes[1].reward);
    });
  });
}
