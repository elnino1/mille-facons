import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mille_facons/shared/monster.dart';
import 'package:mille_facons/shared/monster_painter.dart';

void main() {
  paintSmoke();
  test('default monster is the round family', () {
    const m = MonsterConfig();
    expect(m.family, MonsterFamily.rond);
    expect(m.eyes, 2);
    expect(m.accessory, isNull);
    expect(monsterColors.length, 6);
  });

  test('json round trip keeps every field', () {
    const m = MonsterConfig(
      family: MonsterFamily.dragon,
      colorIndex: 4,
      eyes: 5,
      fur: Fur.spikes,
      accessory: Accessory.crown,
    );
    expect(MonsterConfig.fromJson(m.toJson()), m);
  });

  test('json round trip without accessory', () {
    const m = MonsterConfig(fur: Fur.short);
    expect(MonsterConfig.fromJson(m.toJson()), m);
  });

  test('invalid json falls back to safe values', () {
    final m = MonsterConfig.fromJson({
      'family': 'unknown',
      'colorIndex': 99,
      'eyes': 12,
      'fur': 3,
      'accessory': 'nope',
    });
    expect(m.family, MonsterFamily.rond);
    expect(m.colorIndex, monsterColors.length - 1);
    expect(m.eyes, maxEyes);
    expect(m.fur, Fur.none);
    expect(m.accessory, isNull);
  });

  test('copyWith can clear the accessory', () {
    final m = const MonsterConfig(accessory: Accessory.cap).copyWith(clearAccessory: true);
    expect(m.accessory, isNull);
  });
}

void paintSmoke() {
  testWidgets('every family, fur, eye count and accessory paints', (tester) async {
    for (final family in MonsterFamily.values) {
      for (final fur in Fur.values) {
        for (var eyes = minEyes; eyes <= maxEyes; eyes++) {
          for (final acc in [null, ...Accessory.values]) {
            await tester.pumpWidget(Directionality(
              textDirection: TextDirection.ltr,
              child: MonsterView(
                config: MonsterConfig(family: family, fur: fur, eyes: eyes, accessory: acc),
                size: 120,
              ),
            ));
            expect(tester.takeException(), isNull);
          }
        }
      }
    }
  });
}
