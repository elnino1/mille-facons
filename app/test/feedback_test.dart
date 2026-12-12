import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mille_facons/app.dart';
import 'package:mille_facons/math/decomposition.dart';
import 'package:mille_facons/math/representations/hands_view.dart';
import 'package:mille_facons/math/representations/ten_frame.dart';
import 'package:mille_facons/math/scenes/count_on_scene.dart';
import 'package:mille_facons/math/scenes/fill_frame_scene.dart';
import 'package:mille_facons/math/scenes/i_see_scene.dart';
import 'package:mille_facons/math/scenes/two_hands_scene.dart';
import 'package:mille_facons/math/topics.dart';
import 'package:mille_facons/screens/home_screen.dart';
import 'package:mille_facons/screens/scene_player_screen.dart';
import 'package:mille_facons/shared/monster.dart';
import 'package:mille_facons/shared/monster_goal.dart';
import 'package:mille_facons/shared/monster_painter.dart';
import 'package:mille_facons/shared/ui/widgets.dart';

import 'helpers.dart';

Future<void> longPress(WidgetTester tester, Finder f) async {
  final g = await tester.startGesture(tester.getCenter(f));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1600));
  await g.up();
  await tester.pumpAndSettle();
}

void main() {
  layoutTests();
  group('scene player: written reminder', () {
    testWidgets('top bar shows topic and exercise; caption follows the instruction', (tester) async {
      final env = await TestEnv.create();
      useTabletSurface(tester);
      final topic = topics[0];
      final scene = topic.scenes.firstWhere((s) => s.id == 'see');
      await tester.pumpWidget(env.wrap(ScenePlayerScreen(topic: topic, scene: scene)));
      await tester.pump();
      await tester.pump();
      expect(find.text('Voir les quantités · Je vois'), findsOneWidget);
      expect(find.byKey(const ValueKey('caption')), findsOneWidget);
      expect(find.text('Combien y en a-t-il ?'), findsOneWidget);
      // Changes when the instruction changes.
      final ctrlText = env.speech.spoken.first;
      expect(ctrlText, contains('Combien'));
    });

    testWidgets('fill frame caption recalls the starting count', (tester) async {
      final env = await TestEnv.create();
      useTabletSurface(tester);
      final topic = topics[1];
      final scene = topic.scenes.firstWhere((s) => s.id == 'frame');
      await tester.pumpWidget(env.wrap(ScenePlayerScreen(topic: topic, scene: scene)));
      await tester.pump();
      await tester.pump();
      expect(find.text('Compléments à 10 · Remplis le cadre'), findsOneWidget);
      expect(find.textContaining('Il y a déjà 9 ronds verts'), findsOneWidget);
    });

    testWidgets('count on: caption switches from counting to the question', (tester) async {
      final env = await TestEnv.create();
      useTabletSurface(tester);
      final topic = topics[0];
      final scene = topic.scenes.firstWhere((s) => s.id == 'counton');
      await tester.pumpWidget(env.wrap(ScenePlayerScreen(topic: topic, scene: scene)));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('on compte à partir de 5'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('counter0')));
      await tester.pump();
      expect(find.text('Combien y en a-t-il en tout ?'), findsOneWidget);
    });
  });

  group('queued counting', () {
    testWidgets('count on: numbers are queued, the question follows without interrupting', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => CountOnScene(controller: c, random: seeded(2)));
      final (box, loose) = CountOnScene.plan(seeded(2)).first;
      expect(loose, 1);
      h.env.speech.spoken.clear();
      h.env.speech.interrupts.clear();
      await tester.tap(find.byKey(const ValueKey('counter0')));
      await tester.pump();
      expect(h.env.speech.interrupts, [false]);
      expect(h.env.speech.spoken.single, contains('six'));
      // Second round: two counters, first number queued then the last one + question.
      await tester.tap(choice(box + loose));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('next')));
      await tester.pump();
      h.env.speech.spoken.clear();
      h.env.speech.interrupts.clear();
      await tester.tap(find.byKey(const ValueKey('counter0')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('counter1')));
      await tester.pump();
      expect(h.env.speech.interrupts, [false, false]);
    });

    testWidgets('fill the frame: each tapped cell queues its number', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => FillFrameScene(controller: c, random: seeded()));
      // Skip to a round with several missing cells.
      final plan = FillFrameScene.plan(seeded());
      var frame = tester.widget<TenFrame>(find.byType(TenFrame));
      for (var i = plan[0]; i < 10; i++) {
        frame.onCellTap!(i);
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('next')));
      await tester.pump();
      h.env.speech.spoken.clear();
      h.env.speech.interrupts.clear();
      frame = tester.widget<TenFrame>(find.byType(TenFrame));
      final k = plan[1];
      for (var i = k; i < 10; i++) {
        frame.onCellTap!(i);
        await tester.pump();
      }
      expect(h.env.speech.interrupts.every((x) => !x), isTrue);
      expect(h.env.speech.spoken.length, 10 - k); // numbers up to 9, then the praise
    });
  });

  group('fill the frame: running count', () {
    testWidgets('chips update live, then "4 et 6 font 10"', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => FillFrameScene(controller: c, random: seeded()));
      final plan = FillFrameScene.plan(seeded());
      var frame = tester.widget<TenFrame>(find.byType(TenFrame));
      for (var i = plan[0]; i < 10; i++) {
        frame.onCellTap!(i);
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('next')));
      await tester.pump();
      final k = plan[1];
      expect(h.env.speech.spoken.any((s) => s.contains('Il y a déjà')), isTrue);
      String t(String key) => tester.widget<Text>(find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(Text))).data!;
      expect(t('chip-start'), '$k');
      expect(t('chip-added'), '0');
      expect(find.text('il en manque ${10 - k}'), findsOneWidget);
      frame = tester.widget<TenFrame>(find.byType(TenFrame));
      frame.onCellTap!(k);
      await tester.pump();
      expect(t('chip-added'), '1');
      expect(tester.widget<Text>(find.byKey(const ValueKey('chip-total'))).data, '${k + 1}');
      expect(find.text('il en manque ${10 - k - 1}'), findsOneWidget);
      for (var i = k + 1; i < 10; i++) {
        tester.widget<TenFrame>(find.byType(TenFrame)).onCellTap!(i);
        await tester.pump();
      }
      expect(find.text('$k et ${10 - k} font 10'), findsOneWidget);
    });
  });

  group('I see up to 20', () {
    test('plan: 2 values <= 6, 2 in 7-10, 2 in 11-20; first one easy', () {
      for (var seed = 0; seed < 30; seed++) {
        final v = ISeeScene.planValues(seeded(seed));
        expect(v.length, 6);
        expect(v[0], lessThanOrEqualTo(3));
        expect(v.sublist(0, 2).every((x) => x >= 2 && x <= 6), isTrue);
        expect(v.sublist(2, 4).every((x) => x >= 7 && x <= 10), isTrue);
        expect(v.sublist(4).every((x) => x >= 11 && x <= 20), isTrue);
        expect(v.toSet().length, 6);
      }
    });

    test('decomposition of 11..20 is "10 et n"', () {
      for (var n = 11; n <= 20; n++) {
        expect(decompose(n), (10, n - 10));
      }
      expect(decompositionSpoken(13), 'treize, c\'est dix et trois');
      expect(decompose(7), (5, 2));
    });

    testWidgets('teen rounds show a double ten-frame, choices stay in 11..20, decomposition is shown',
        (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => ISeeScene(controller: c, random: seeded()));
      final values = ISeeScene.planValues(seeded());
      for (final v in values.sublist(0, 4)) {
        await tester.tap(choice(v));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('next')));
        await tester.pump();
      }
      final teen = values[4];
      expect(find.byType(DoubleTenFrame), findsOneWidget);
      final choices = tester.widgetList<ChoiceButton>(anyChoice).map((c) => c.value).toList();
      expect(choices.length, 3);
      expect(choices.every((c) => c >= 11 && c <= 20), isTrue);
      expect(choices, contains(teen));
      await tester.pump(seeDuration + const Duration(milliseconds: 100));
      expect(find.byType(DoubleTenFrame), findsNothing);
      expect(find.byKey(const ValueKey('cover')), findsOneWidget);
      h.controller.onDontKnow!();
      await tester.pump();
      expect(find.text('$teen = 10 et ${teen - 10}'), findsOneWidget);
      expect(h.env.speech.spoken.last, contains('dix et'));
      await unmount(tester);
    });
  });

  group('hands', () {
    testWidgets('two hands scene speaks about folded fingers', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => TwoHandsScene(controller: c, random: seeded()));
      h.controller.onDontKnow!();
      await tester.pump();
      expect(h.env.speech.spoken.last, contains('repliés'));
      expect(h.env.speech.spoken.last, isNot(contains('baissés en bleu')));
    });

    test('painter repaints only when something changes', () {
      final a = HandsPainter(3, 2, false);
      expect(a.shouldRepaint(HandsPainter(3, 2, false)), isFalse);
      expect(a.shouldRepaint(HandsPainter(3, 2, true)), isTrue);
      expect(a.shouldRepaint(HandsPainter(4, 2, false)), isTrue);
    });
  });

  group('goal and intro', () {
    testWidgets('home shows the goal: found vs to discover, with future silhouettes', (tester) async {
      final env = await TestEnv.create();
      useTabletSurface(tester);
      await tester.pumpWidget(env.wrap(const HomeScreen()));
      await tester.pump();
      expect(totalMonsters, 6);
      expect(find.text('1 / 6'), findsOneWidget);
      expect(tester.widget<MonsterView>(find.byKey(const ValueKey('goal-rond'))).silhouette, isFalse);
      expect(tester.widget<MonsterView>(find.byKey(const ValueKey('goal-montagne'))).silhouette, isTrue);
      expect(tester.widget<MonsterView>(find.byKey(const ValueKey('goal-dragon'))).silhouette, isTrue);
      for (var i = 0; i < 3; i++) {
        expect(find.byKey(ValueKey('goal-future-$i')), findsOneWidget);
      }
      expect(find.text('?'), findsNWidgets(3));
      await tester.tap(find.byKey(const ValueKey('goal')));
      await tester.pump();
      expect(env.speech.spoken.last, 'Tu as trouvé 1 monstre sur 6.');
    });

    testWidgets('goal count grows with unlocked families', (tester) async {
      final env = await TestEnv.create();
      await env.rewards.completeScene(
        topicId: 'quantites',
        sceneId: 'linked',
        accessory: Accessory.cap,
        topicFamily: MonsterFamily.montagne,
      );
      useTabletSurface(tester);
      await tester.pumpWidget(env.wrap(const HomeScreen()));
      await tester.pump();
      expect(find.text('2 / 6'), findsOneWidget);
      expect(tester.widget<MonsterView>(find.byKey(const ValueKey('goal-montagne'))).silhouette, isFalse);
    });

    testWidgets('goal hidden when rewards are off', (tester) async {
      final env = await TestEnv.create();
      await env.settings.update(env.settings.value.copyWith(rewardsEnabled: false));
      useTabletSurface(tester);
      await tester.pumpWidget(env.wrap(const HomeScreen()));
      await tester.pump();
      expect(find.byKey(const ValueKey('goal')), findsNothing);
    });

    testWidgets('collection button shows a monster, not a star', (tester) async {
      final env = await TestEnv.create();
      useTabletSurface(tester);
      await tester.pumpWidget(env.wrap(const HomeScreen()));
      await tester.pump();
      final button = find.byKey(const ValueKey('collection'));
      expect(find.descendant(of: button, matching: find.byType(MonsterView)), findsOneWidget);
      expect(find.descendant(of: button, matching: find.byIcon(Icons.star_outline_rounded)), findsNothing);
    });

    testWidgets('first launch: spoken intro, then home; never shown again', (tester) async {
      final env = await TestEnv.create();
      useTabletSurface(tester);
      await tester.pumpWidget(MilleFaconsApp(settings: env.settings, rewards: env.rewards, speech: env.speech));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('intro-caption')), findsOneWidget);
      expect(find.byKey(const ValueKey('monster')), findsNothing);
      expect(env.speech.spoken.last, contains('collectionner des monstres'));
      await tester.tap(find.byKey(const ValueKey('intro-next')));
      await tester.pump();
      expect(env.speech.spoken.last, contains('nouveau monstre'));
      await tester.tap(find.byKey(const ValueKey('intro-next')));
      await tester.pump();
      expect(env.speech.spoken.last, contains('accessoire'));
      await tester.tap(find.byKey(const ValueKey('intro-next')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('monster')), findsOneWidget);
      expect(env.settings.value.introSeen, isTrue);
      // Next launch goes straight to the home screen.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(MilleFaconsApp(settings: env.settings, rewards: env.rewards, speech: env.speech));
      await tester.pump();
      expect(find.byKey(const ValueKey('intro-caption')), findsNothing);
      expect(find.byKey(const ValueKey('monster')), findsOneWidget);
    });

    testWidgets('the intro can be skipped', (tester) async {
      final env = await TestEnv.create();
      useTabletSurface(tester);
      await tester.pumpWidget(MilleFaconsApp(settings: env.settings, rewards: env.rewards, speech: env.speech));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('intro-skip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('monster')), findsOneWidget);
    });

    testWidgets('settings replay the intro', (tester) async {
      final env = await TestEnv.create();
      await env.settings.update(env.settings.value.copyWith(introSeen: true));
      useTabletSurface(tester);
      await tester.pumpWidget(env.wrap(const HomeScreen()));
      await tester.pump();
      await longPress(tester, find.byKey(const ValueKey('settings-gate')));
      await tester.tap(find.byKey(const ValueKey('replay-intro')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('intro-caption')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('intro-skip')));
      await tester.pumpAndSettle();
      expect(find.text('Réglages'), findsOneWidget);
    });
  });

  testWidgets('settings: speed slider has 5 steps and stores a relative speed', (tester) async {
    final env = await TestEnv.create();
    useTabletSurface(tester);
    await tester.pumpWidget(env.wrap(const HomeScreen()));
    await tester.pump();
    await longPress(tester, find.byKey(const ValueKey('settings-gate')));
    final slider = tester.widget<Slider>(find.byKey(const ValueKey('rate-slider')));
    expect(slider.divisions, 4);
    expect(slider.value, 1.0);
    expect(find.text('plus lent'), findsOneWidget);
    expect(find.text('plus rapide'), findsOneWidget);
    slider.onChanged!(1.2);
    await tester.pump();
    expect(env.settings.value.speechSpeed, 1.2);
  });
}

void layoutTests() {
  for (final size in const [Size(820, 1180), Size(390, 844), Size(1180, 820)]) {
    testWidgets('player, home and intro lay out without overflow at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final topic in topics) {
        for (final scene in topic.scenes) {
          final env = await TestEnv.create();
          await tester.pumpWidget(env.wrap(ScenePlayerScreen(topic: topic, scene: scene)));
          await tester.pump();
          await tester.pump(const Duration(seconds: 3));
          expect(tester.takeException(), isNull, reason: '${topic.id}/${scene.id} at $size');
          await unmount(tester);
        }
      }
      final env = await TestEnv.create();
      await tester.pumpWidget(env.wrap(const HomeScreen()));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'home at $size');
      await tester.pumpWidget(MilleFaconsApp(settings: env.settings, rewards: env.rewards, speech: env.speech));
      await tester.pump();
      for (var i = 0; i < 3; i++) {
        expect(tester.takeException(), isNull, reason: 'intro $i at $size');
        await tester.tap(find.byKey(const ValueKey('intro-next')));
        await tester.pump();
      }
      await unmount(tester);
    });
  }
}
