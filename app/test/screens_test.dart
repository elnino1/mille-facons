import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mille_facons/math/topics.dart';
import 'package:mille_facons/screens/home_screen.dart';
import 'package:mille_facons/shared/monster.dart';
import 'package:mille_facons/shared/settings.dart';
import 'package:mille_facons/shared/speech_service.dart';

import 'helpers.dart';

Future<void> pumpHome(WidgetTester tester, TestEnv env) async {
  useTabletSurface(tester);
  await tester.pumpWidget(env.wrap(const HomeScreen()));
  await tester.pump();
}

void main() {
  testWidgets('home: monster, two topic tiles, collection and gear', (tester) async {
    final env = await TestEnv.create();
    await pumpHome(tester, env);
    expect(find.byKey(const ValueKey('monster')), findsOneWidget);
    expect(find.byKey(const ValueKey('topic-quantites')), findsOneWidget);
    expect(find.byKey(const ValueKey('topic-complements')), findsOneWidget);
    expect(find.byKey(const ValueKey('collection')), findsOneWidget);
    expect(find.byKey(const ValueKey('settings-gate')), findsOneWidget);
  });

  testWidgets('settings only open after a ~1.5 s long press', (tester) async {
    final env = await TestEnv.create();
    await pumpHome(tester, env);
    final gate = tester.getCenter(find.byKey(const ValueKey('settings-gate')));
    // Short press: nothing.
    await tester.tapAt(gate);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Réglages'), findsNothing);
    // Released too early: nothing.
    var g = await tester.startGesture(gate);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1000));
    await g.up();
    await tester.pump(const Duration(milliseconds: 2000));
    expect(find.text('Réglages'), findsNothing);
    // Long press: opens.
    g = await tester.startGesture(gate);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));
    await g.up();
    await tester.pumpAndSettle();
    expect(find.text('Réglages'), findsOneWidget);
  });

  testWidgets('settings are edited and persisted', (tester) async {
    final env = await TestEnv.create();
    env.speech.voices = frenchVoices([
      {'name': 'Thomas', 'locale': 'fr-FR'},
      {'name': 'Amélie', 'locale': 'fr-CA'},
    ]);
    await pumpHome(tester, env);
    final gate = tester.getCenter(find.byKey(const ValueKey('settings-gate')));
    final g = await tester.startGesture(gate);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));
    await g.up();
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('name-field')), 'Sam');
    await tester.tap(find.byKey(const ValueKey('voice-Thomas')));
    await tester.pump();
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.byKey(const ValueKey('motion-switch')), 200, scrollable: list);
    await tester.tap(find.byKey(const ValueKey('rewards-switch')));
    await tester.tap(find.byKey(const ValueKey('motion-switch')));
    await tester.tap(find.byKey(const ValueKey('music-switch')));
    await tester.tap(find.byKey(const ValueKey('sounds-switch')));
    await tester.pump();
    final v = env.settings.value;
    expect(v.name, 'Sam');
    expect(v.voice, const VoiceChoice(name: 'Thomas', locale: 'fr-FR'));
    expect(v.rewardsEnabled, isFalse);
    expect(v.reducedMotion, isTrue);
    expect(v.musicEnabled, isFalse);
    expect(v.soundsEnabled, isFalse);
    expect(SettingsStore(env.prefs).value, v);
    expect(env.speech.spoken.last, voicePreviewSentence);
    expect(env.speech.voice, const VoiceChoice(name: 'Thomas', locale: 'fr-FR'));
  });

  testWidgets('topic -> scene -> finish gives an accessory, then the unlock screen', (tester) async {
    final env = await TestEnv.create();
    await env.settings.update(env.settings.value.copyWith(name: 'Sam'));
    await pumpHome(tester, env);
    await tester.tap(find.byKey(const ValueKey('topic-quantites')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('scene-linked')));
    await tester.pumpAndSettle();

    // Repeat button replays the instruction.
    final before = env.speech.spoken.length;
    await tester.tap(find.byKey(const ValueKey('repeat')));
    await tester.pump();
    expect(env.speech.spoken.length, before + 1);
    expect(env.speech.spoken.last, env.speech.spoken[before - 1]);

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const ValueKey('plus')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey('done')));
    await tester.pumpAndSettle();
    expect(env.rewards.progress.accessories, {Accessory.cap});
    expect(env.rewards.progress.unlockedFamilies, contains(MonsterFamily.montagne));
    expect(env.speech.spoken.last, contains('Sam'));
    expect(env.speech.spoken.last, contains('casquette'));

    await tester.tap(find.byKey(const ValueKey('continue')));
    await tester.pumpAndSettle();
    expect(find.text('Nouveau monstre !'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('use-monster')));
    await tester.pumpAndSettle();
    expect(env.rewards.monster.family, MonsterFamily.montagne);
    // Back on the topic screen, the scene shows its done mark.
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  testWidgets('replaying a finished scene shows no new reward and no unlock', (tester) async {
    final env = await TestEnv.create();
    await env.rewards.completeScene(
      topicId: 'quantites',
      sceneId: 'linked',
      accessory: Accessory.cap,
      topicFamily: MonsterFamily.montagne,
    );
    await pumpHome(tester, env);
    await tester.tap(find.byKey(const ValueKey('topic-quantites')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('scene-linked')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const ValueKey('plus')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey('done')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('continue')));
    await tester.pumpAndSettle();
    expect(find.text('Nouveau monstre !'), findsNothing);
    expect(find.byKey(const ValueKey('scene-linked')), findsOneWidget);
  });

  testWidgets('rewards disabled: no unlock screen, but progress is kept', (tester) async {
    final env = await TestEnv.create();
    await env.settings.update(env.settings.value.copyWith(rewardsEnabled: false));
    await pumpHome(tester, env);
    expect(find.byKey(const ValueKey('collection')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('topic-quantites')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('scene-linked')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const ValueKey('plus')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey('done')));
    await tester.pumpAndSettle();
    expect(env.speech.spoken.last, isNot(contains('gagné')));
    await tester.tap(find.byKey(const ValueKey('continue')));
    await tester.pumpAndSettle();
    expect(find.text('Nouveau monstre !'), findsNothing);
    expect(env.rewards.progress.accessories, {Accessory.cap});
  });

  testWidgets('"je ne sais pas" is visible in answer scenes and not in the linked view', (tester) async {
    final env = await TestEnv.create();
    await pumpHome(tester, env);
    await tester.tap(find.byKey(const ValueKey('topic-quantites')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('scene-see')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dontknow')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('dontknow')));
    await tester.pump();
    expect(find.byKey(const ValueKey('next')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('back')));
    await tester.pumpAndSettle();
  });

  testWidgets('monster editor changes are applied and persisted', (tester) async {
    final env = await TestEnv.create();
    await pumpHome(tester, env);
    await tester.tap(find.byKey(const ValueKey('monster')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('color-3')));
    await tester.tap(find.byKey(const ValueKey('eyes-4')));
    await tester.tap(find.byKey(const ValueKey('fur-spikes')));
    await tester.pump();
    expect(env.rewards.monster.colorIndex, 3);
    expect(env.rewards.monster.eyes, 4);
    expect(env.rewards.monster.fur, Fur.spikes);
    // Locked family cannot be chosen.
    await tester.tap(find.byKey(const ValueKey('family-dragon')), warnIfMissed: false);
    await tester.pump();
    expect(env.rewards.monster.family, MonsterFamily.rond);
  });

  testWidgets('collection shows earned and locked items; tapping wears an accessory', (tester) async {
    final env = await TestEnv.create();
    await env.rewards.completeScene(
      topicId: 'complements',
      sceneId: 'frame',
      accessory: Accessory.scarf,
      topicFamily: MonsterFamily.dragon,
    );
    await env.rewards.completeScene(
      topicId: 'complements',
      sceneId: 'hands',
      accessory: Accessory.bowtie,
      topicFamily: MonsterFamily.dragon,
    );
    await pumpHome(tester, env);
    await tester.tap(find.byKey(const ValueKey('collection')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.lock_outline), findsNWidgets(15 + 2)); // 15 accessories + montagne + aquatique
    await tester.tap(find.byKey(const ValueKey('accessory-bowtie')));
    await tester.pump();
    expect(env.rewards.monster.accessory, Accessory.bowtie);
    await tester.tap(find.byKey(const ValueKey('accessory-bowtie')));
    await tester.pump();
    expect(env.rewards.monster.accessory, isNull);
  });

  for (final size in const [Size(820, 1180), Size(390, 844), Size(1180, 820)]) {
    testWidgets('every scene lays out without overflow at $size', (tester) async {
      for (final topic in topics) {
        for (final scene in topic.scenes) {
          final env = await TestEnv.create();
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final h = SceneHarness(env);
          await tester.pumpWidget(env.wrap(Scaffold(
            body: Builder(builder: (ctx) => scene.builder(ctx, h.controller)),
          )));
          await tester.pump();
          await tester.pump(const Duration(seconds: 3));
          expect(tester.takeException(), isNull, reason: '${topic.id}/${scene.id} at $size');
          await unmount(tester);
        }
      }
    });
  }
}

