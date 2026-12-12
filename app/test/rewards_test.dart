import 'package:flutter_test/flutter_test.dart';
import 'package:mille_facons/shared/monster.dart';
import 'package:mille_facons/shared/rewards.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('first completion grants the accessory and the topic family', () {
    final (p, r) = const Progress().complete(
      topicId: 't',
      sceneId: 's1',
      accessory: Accessory.cap,
      topicFamily: MonsterFamily.montagne,
    );
    expect(r.firstTime, isTrue);
    expect(r.newAccessory, Accessory.cap);
    expect(r.newFamily, MonsterFamily.montagne);
    expect(p.accessories, {Accessory.cap});
    expect(p.unlockedFamilies, {MonsterFamily.rond, MonsterFamily.montagne});
    expect(p.isDone('t', 's1'), isTrue);
  });

  test('second scene of the same topic gives an accessory but no new family', () {
    var p = const Progress();
    (p, _) = p.complete(topicId: 't', sceneId: 's1', accessory: Accessory.cap, topicFamily: MonsterFamily.montagne);
    final (p2, r) =
        p.complete(topicId: 't', sceneId: 's2', accessory: Accessory.glasses, topicFamily: MonsterFamily.montagne);
    expect(r.newAccessory, Accessory.glasses);
    expect(r.newFamily, isNull);
    expect(p2.accessories, {Accessory.cap, Accessory.glasses});
    expect(p2.doneCountInTopic('t'), 2);
  });

  test('replaying a scene gives nothing and loses nothing', () {
    var p = const Progress();
    (p, _) = p.complete(topicId: 't', sceneId: 's1', accessory: Accessory.cap, topicFamily: MonsterFamily.montagne);
    final (p2, r) =
        p.complete(topicId: 't', sceneId: 's1', accessory: Accessory.cap, topicFamily: MonsterFamily.montagne);
    expect(r.firstTime, isFalse);
    expect(r.newAccessory, isNull);
    expect(p2.accessories, p.accessories);
    expect(p2.unlockedFamilies, p.unlockedFamilies);
  });

  test('a locked family or unowned accessory cannot be equipped', () {
    final p = const Progress().withMonster(
      const MonsterConfig(family: MonsterFamily.dragon, accessory: Accessory.crown, eyes: 4),
    );
    expect(p.monster.family, MonsterFamily.rond);
    expect(p.monster.accessory, isNull);
    expect(p.monster.eyes, 4);
  });

  test('progress json round trip', () {
    var p = const Progress();
    (p, _) = p.complete(topicId: 'a', sceneId: 'b', accessory: Accessory.scarf, topicFamily: MonsterFamily.dragon);
    p = p.withMonster(p.monster.copyWith(family: MonsterFamily.dragon, accessory: Accessory.scarf, colorIndex: 3));
    final back = Progress.fromJson(p.toJson());
    expect(back.monster, p.monster);
    expect(back.accessories, p.accessories);
    expect(back.unlockedFamilies, p.unlockedFamilies);
    expect(back.completedScenes, p.completedScenes);
  });

  test('store persists and auto-equips the first accessory', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = RewardsStore(prefs);
    final r = await store.completeScene(
      topicId: 't',
      sceneId: 's',
      accessory: Accessory.headphones,
      topicFamily: MonsterFamily.montagne,
    );
    expect(r.newFamily, MonsterFamily.montagne);
    expect(store.monster.accessory, Accessory.headphones);
    final reloaded = RewardsStore(prefs);
    expect(reloaded.progress.accessories, {Accessory.headphones});
    expect(reloaded.progress.unlockedFamilies, contains(MonsterFamily.montagne));
    expect(reloaded.monster.accessory, Accessory.headphones);
  });

  test('corrupt stored progress falls back to the start state', () async {
    SharedPreferences.setMockInitialValues({RewardsStore.prefsKey: 'oops'});
    final store = RewardsStore(await SharedPreferences.getInstance());
    expect(store.progress.accessories, isEmpty);
    expect(store.monster.family, MonsterFamily.rond);
  });
}
