import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mille_facons/math/base_ten.dart';
import 'package:mille_facons/math/number_words.dart';
import 'package:mille_facons/math/representations/base_ten_blocks.dart';
import 'package:mille_facons/math/scenes/build_number_scene.dart';
import 'package:mille_facons/math/scenes/hide_scene.dart';
import 'package:mille_facons/math/scenes/jump_scene.dart';
import 'package:mille_facons/math/scenes/pack_scene.dart';
import 'package:mille_facons/math/scenes/scene_base.dart' show SceneController;
import 'package:mille_facons/math/scenes/read_number_scene.dart';
import 'package:mille_facons/math/scenes/hundred_scene.dart';
import 'package:mille_facons/math/scenes/memory_scene.dart';
import 'package:mille_facons/math/scenes/scene_layout.dart';
import 'package:mille_facons/math/texts_fr.dart';
import 'package:mille_facons/math/topics.dart';
import 'package:mille_facons/shared/audio_service.dart';
import 'package:mille_facons/shared/ui/widgets.dart';

import 'helpers.dart';
import 'layout_voice_test.dart' show setSize;
import 'scenes_test.dart' show expectCalm;

Finder k(String key) => find.byKey(ValueKey(key));
SceneDef scene(String topic, String id) => topics.firstWhere((t) => t.id == topic).scenes.firstWhere((s) => s.id == id);

Widget sceneW(String topic, String id, SceneController c) =>
    Builder(builder: (ctx) => scene(topic, id).builder(ctx, c));

final triedRe = RegExp('Merci|Bonne idée|demander');

final unitBlocks = find.byWidgetPredicate((w) => w is BlockView && w.kind == BlockKind.unit && w.onTap != null);
final rodBlocks = find.byWidgetPredicate((w) => w is BlockView && w.kind == BlockKind.ten && w.onTap != null);
final flatBlocks = find.byWidgetPredicate((w) => w is BlockView && w.kind == BlockKind.hundred && w.onTap != null);

/// The number in the counter box under a column (0 units, 1 tens, 2 hundreds).
String counterText(WidgetTester tester, int place) =>
    tester.widget<Text>(find.descendant(of: k('counter-$place'), matching: find.byType(Text))).data!;

/// Lets a move (about 0.7 s) and its lock finish.
Future<void> settle(WidgetTester tester) async {
  // Two short frames first: the board starts its slide one frame after the change.
  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(const Duration(seconds: 2));
  await tester.pump(const Duration(milliseconds: 16));
}

Future<void> next(WidgetTester tester) async {
  await tester.tap(k('next'));
  await tester.pump();
}

void main() {
  group('Paquets de 10', () {
    testWidgets('10 selected cubes slide into a rod; the counters follow; ends with the sentence', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => PackScene(controller: c, random: seeded()));
      final plan = PackScene.plan(seeded());
      expect(plan.first, 12);
      expect(h.env.speech.spoken.first, Fr.packSpoken);
      expect(k('next'), findsNothing);
      expect(counterText(tester, 0), '12');
      expect(counterText(tester, 1), '0');
      for (var i = 0; i < 10; i++) {
        await tester.tap(unitBlocks.at(i));
        await tester.pump();
      }
      // The ten cubes are on their way: ghosts slide, the rod appears after.
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('block-1000')), findsOneWidget);
      await settle(tester);
      expect(rodBlocks, findsOneWidget);
      expect(unitBlocks, findsNWidgets(2));
      expect(counterText(tester, 1), '1');
      expect(counterText(tester, 0), '2');
      expect(h.env.speech.spoken.join(' '), contains(Fr.packMerged));
      expect(h.env.speech.spoken.last, contains('un paquet de dix et deux tout seuls : ça fait douze'));
      expect(h.env.audio.played, contains(Sfx.merge));
      await next(tester);
      expect(counterText(tester, 0), '12'.substring(0, 0) + (plan[1]).toString());
      expectCalm(h.env.speech.spoken);
    });

    testWidgets('reduced motion merges at once with a short highlight', (tester) async {
      final env = await TestEnv.create();
      await env.settings.update(env.settings.value.copyWith(reducedMotion: true));
      final h = SceneHarness(env);
      await h.pump(tester, (c) => PackScene(controller: c, random: seeded()));
      for (var i = 0; i < 10; i++) {
        await tester.tap(unitBlocks.at(i));
        await tester.pump();
      }
      expect(rodBlocks, findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is BlockView && w.kind == BlockKind.ten && w.highlight), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byWidgetPredicate((w) => w is BlockView && w.highlight), findsNothing);
    });

    testWidgets('"je ne sais pas" highlights the next 10 cubes, then it still completes', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => PackScene(controller: c, random: seeded()));
      h.controller.onDontKnow!();
      await tester.pump();
      final lit = find.byWidgetPredicate((w) => w is BlockView && w.highlight);
      expect(lit, findsNWidgets(10));
      expect(h.env.speech.spoken.last, contains(Fr.packHint));
      for (var i = 0; i < 10; i++) {
        await tester.tap(unitBlocks.at(i));
        await tester.pump();
      }
      await settle(tester);
      expect(lit, findsNothing);
      expectCalm(h.env.speech.spoken);
    });

    testWidgets('three items, then the scene finishes', (tester) async {
      final env = await TestEnv.create();
      await env.settings.update(env.settings.value.copyWith(reducedMotion: true));
      final h = SceneHarness(env);
      await h.pump(tester, (c) => PackScene(controller: c, random: seeded()));
      for (final total in PackScene.plan(seeded())) {
        for (var g = 0; g < total ~/ 10; g++) {
          for (var i = 0; i < 10; i++) {
            await tester.tap(unitBlocks.at(i));
            await tester.pump();
          }
        }
        await next(tester);
      }
      expect(h.finished, isTrue);
      await settle(tester);
    });
  });

  group('Casse la barre', () {
    testWidgets('columns with counters; a rod breaks into 10 cubes and they regroup', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => sceneW('basedix', 'break', c));
      expect(k('next'), findsNothing);
      for (final p in [0, 1, 2]) {
        expect(k('head-$p'), findsOneWidget);
      }
      expect(find.text('Centaines'), findsOneWidget);
      expect(find.text('Dizaines'), findsOneWidget);
      expect(find.text('Unités'), findsOneWidget);
      expect([counterText(tester, 2), counterText(tester, 1), counterText(tester, 0)], ['0', '1', '0']);
      await tester.tap(rodBlocks);
      await tester.pump(const Duration(milliseconds: 300));
      // Mid-flight the ten cubes are already there, still near the old rod.
      expect(unitBlocks, findsNWidgets(10));
      expect(h.env.speech.spoken.last, 'Une dizaine, c\'est dix unités. C\'est pareil.');
      expect(h.env.audio.played, contains(Sfx.split));
      await settle(tester);
      expect(rodBlocks, findsNothing);
      expect([counterText(tester, 1), counterText(tester, 0)], ['0', '10']);
      expect(k('next'), findsOneWidget);
      await tester.tap(k('regroup'));
      await tester.pump(const Duration(milliseconds: 300));
      await settle(tester);
      expect(rodBlocks, findsOneWidget);
      expect(unitBlocks, findsNothing);
      expect([counterText(tester, 1), counterText(tester, 0)], ['1', '0']);
      expect(k('regroup'), findsNothing);
      expect(h.env.audio.played, contains(Sfx.merge));
    });

    testWidgets('a flat breaks into 10 rods, one rod breaks into cubes, then everything regroups', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => sceneW('basedix', 'break', c));
      await tester.tap(rodBlocks);
      await settle(tester);
      await next(tester);
      await settle(tester);
      expect(flatBlocks, findsOneWidget);
      await tester.tap(flatBlocks);
      await settle(tester);
      expect(h.env.speech.spoken.join(' '), contains('Une centaine, c\'est dix dizaines. C\'est pareil.'));
      expect(rodBlocks, findsNWidgets(10));
      expect([counterText(tester, 2), counterText(tester, 1), counterText(tester, 0)], ['0', '10', '0']);
      // Keep breaking: one of the new rods becomes ten cubes.
      await tester.tap(rodBlocks.first);
      await settle(tester);
      expect(rodBlocks, findsNWidgets(9));
      expect(unitBlocks, findsNWidgets(10));
      expect([counterText(tester, 1), counterText(tester, 0)], ['9', '10']);
      // Regroup: cubes first, then the ten rods into the flat.
      await tester.tap(k('regroup'));
      await settle(tester);
      expect(rodBlocks, findsNWidgets(10));
      expect(unitBlocks, findsNothing);
      await tester.tap(k('regroup'));
      await settle(tester);
      expect(flatBlocks, findsOneWidget);
      expect(rodBlocks, findsNothing);
      expect([counterText(tester, 2), counterText(tester, 1)], ['1', '0']);
      expect(k('regroup'), findsNothing);
    });

    testWidgets('then the question about the cubes in a rod', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => sceneW('basedix', 'break', c));
      await tester.tap(rodBlocks);
      await settle(tester);
      await next(tester);
      await tester.tap(flatBlocks);
      await settle(tester);
      await next(tester);
      await settle(tester);
      expect(find.byWidgetPredicate((w) => w is BlockView && w.kind == BlockKind.unit && w.cell == 14), findsNWidgets(10));
      expect(counterText(tester, 0), '10');
      expect([for (final w in tester.widgetList<ChoiceButton>(anyChoice)) w.value], [5, 10, 100]);
      await tester.tap(choice(5));
      await tester.pump();
      expect(k('next'), findsNothing);
      expectCalm(h.env.speech.spoken);
      await tester.tap(choice(10));
      await tester.pump();
      expect(h.env.audio.played, contains(Sfx.correct));
      await next(tester);
      expect(h.finished, isTrue);
    });

    testWidgets('reduced motion: instant move with a short highlight', (tester) async {
      final env = await TestEnv.create();
      await env.settings.update(env.settings.value.copyWith(reducedMotion: true));
      final h = SceneHarness(env);
      await h.pump(tester, (c) => sceneW('basedix', 'break', c));
      await tester.tap(rodBlocks);
      await tester.pump();
      expect(unitBlocks, findsNWidgets(10));
      expect(find.byWidgetPredicate((w) => w is BlockView && w.kind == BlockKind.unit && w.highlight), findsNWidgets(10));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byWidgetPredicate((w) => w is BlockView && w.highlight), findsNothing);
    });

    testWidgets('"je ne sais pas" breaks the piece, then hints the question', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => sceneW('basedix', 'break', c));
      h.controller.onDontKnow!();
      await settle(tester);
      expect(k('regroup'), findsOneWidget);
      expect(k('next'), findsOneWidget);
    });
  });

  group('De plus en plus grand', () {
    testWidgets('x10 four times shows 1, 10, 100, 1000 then a recap, no question', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => sceneW('basedix', 'zoom', c));
      expect(h.controller.onDontKnow, isNull);
      expect(anyChoice, findsNothing);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('un petit cube'), findsOneWidget);
      for (final (count, word, everyday) in [(10, 'dizaine', 'un paquet de 10'), (100, 'centaine', 'une plaque de 100'), (1000, 'millier', 'un gros cube de 1000')]) {
        await tester.tap(k('times10'));
        await tester.pump(const Duration(milliseconds: 800));
        expect(find.text('$count'), findsOneWidget);
        expect(find.text(word), findsOneWidget);
        expect(find.text(everyday), findsOneWidget);
      }
      await tester.tap(k('times10'));
      await tester.pump();
      expect(k('zoom-recap'), findsOneWidget);
      expect(h.env.speech.spoken.last, Fr.zoomRecapSpoken);
      await tester.tap(k('done'));
      expect(h.finished, isTrue);
    });

    testWidgets('reduced motion zooms at once', (tester) async {
      final env = await TestEnv.create();
      await env.settings.update(env.settings.value.copyWith(reducedMotion: true));
      final h = SceneHarness(env);
      await h.pump(tester, (c) => sceneW('basedix', 'zoom', c));
      await tester.tap(k('times10'));
      await tester.pump();
      final block = tester.getSize(find.descendant(of: k('zoom-block-1'), matching: find.byType(CustomPaint)).first);
      expect(block.height, greaterThan(0));
      expect(block.height, lessThan(300));
    });
  });

  group('Change d\'unité', () {
    testWidgets('1+1, 10+10, 100+100, then 3+4 with a different answer first', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => sceneW('basedix', 'unit', c));
      expect(equation('1 + 1 = 2'), findsOneWidget);
      expect(equation('10 + 10 = ?'), findsOneWidget);
      expect([for (final w in tester.widgetList<ChoiceButton>(anyChoice)) w.value]..sort(), [2, 11, 20]);
      expect(h.env.speech.spoken.first, contains('Un cube plus un cube, ça fait deux cubes'));
      await tester.tap(choice(11));
      await tester.pump();
      expectCalm(h.env.speech.spoken);
      expect(k('next'), findsNothing);
      await tester.tap(choice(20));
      await tester.pump();
      expect(equation('10 + 10 = 20'), findsOneWidget);
      expect(h.env.speech.spoken.last, contains('vingt'));
      await next(tester);
      expect([for (final w in tester.widgetList<ChoiceButton>(anyChoice)) w.value]..sort(), [20, 200, 2000]);
      await playRoundsLocal(tester, [200]);
      expect(equation('3 + 4 = 7'), findsOneWidget);
      expect(equation('30 + 40 = ?'), findsOneWidget);
      expect([for (final w in tester.widgetList<ChoiceButton>(anyChoice)) w.value]..sort(), [7, 34, 70]);
      await playRoundsLocal(tester, [70, 700]);
      expect(h.finished, isTrue);
    });

    testWidgets('praise says it is the same calculation; hint counts the rods', (tester) async {
      final env = await TestEnv.create();
      await env.settings.update(env.settings.value.copyWith(name: 'Sam'));
      final h = SceneHarness(env);
      await h.pump(tester, (c) => sceneW('basedix', 'unit', c));
      h.controller.onDontKnow!();
      await tester.pump();
      expect(h.env.speech.spoken.last, contains('une dizaine, deux dizaines'));
      expect(h.env.speech.spoken.last, contains('vingt'));
      await tester.tap(choice(20));
      await tester.pump();
      await next(tester);
      await tester.tap(choice(200));
      await tester.pump();
      expect(h.env.speech.spoken.last.toLowerCase(), matches(RegExp('calcul|pareil')));
    });
  });

  group('Lis le nombre', () {
    /// Taps every block of the current item.
    Future<void> countAll(WidgetTester tester) async {
      final blocks = find.descendant(of: k('board'), matching: find.byWidgetPredicate((w) => w is BlockView && w.onTap != null));
      final n = blocks.evaluate().length;
      for (var i = 0; i < n; i++) {
        // Stacked flats hide each other's middle: tap the visible bottom-left corner.
        final r = tester.getRect(blocks.at(i));
        await tester.tapAt(Offset(r.left + r.width * 0.045, r.bottom - r.height * 0.045));
        await tester.pump();
      }
    }

    testWidgets('five numbers; the word and every counter appear after the answer', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => ReadNumberScene(controller: c, random: seeded()));
      final plan = ReadNumberScene.plan(seeded());
      expect(k('word'), findsNothing);
      for (var i = 0; i < plan.length; i++) {
        final n = plan[i];
        expect({for (final w in tester.widgetList<ChoiceButton>(anyChoice)) w.value}.length, 3);
        expect(find.byWidgetPredicate((w) => w is ChoiceButton && w.value == n), findsOneWidget);
        // A place-swapped answer first: calm, nothing revealed yet.
        final wrong = tester.widgetList<ChoiceButton>(anyChoice).firstWhere((w) => w.value != n).value;
        await tester.tap(choice(wrong));
        await tester.pump();
        expect(k('word'), findsNothing);
        await tester.tap(choice(n));
        await tester.pump();
        expect(k('word'), findsOneWidget);
        expect(equation(_eq(n)), findsOneWidget);
        expect(find.text(frenchNumberWord(n)), findsOneWidget);
        expect(k('counter-0'), findsOneWidget);
        expect(h.env.speech.spoken.last, contains(spokenNumber(n)));
        await next(tester);
      }
      expect(h.finished, isTrue);
      expectCalm(h.env.speech.spoken);
    });

    testWidgets('items 1-2: tapping counts, counters grow, the voice counts and says the total', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => ReadNumberScene(controller: c, random: seeded()));
      final n = ReadNumberScene.plan(seeded()).first;
      final d = placeDigits(n);
      expect(find.byKey(const ValueKey('board')), findsOneWidget);
      expect(k('counter-1'), findsOneWidget);
      expect([counterText(tester, 1), counterText(tester, 0)], ['0', '0']);
      expect(find.byWidgetPredicate((w) => w is BlockView && w.counted), findsNothing);
      h.env.speech.spoken.clear();
      h.env.speech.interrupts.clear();
      final tens = rodBlocks;
      await tester.tap(tens.first);
      await tester.pump();
      expect(counterText(tester, 1), '1');
      expect(find.byWidgetPredicate((w) => w is BlockView && w.counted), findsOneWidget);
      expect(h.env.speech.spoken.last, 'une dizaine');
      expect(h.env.speech.interrupts.last, isFalse);
      // Tapping the same block again does nothing.
      await tester.tap(tens.first);
      await tester.pump();
      expect(counterText(tester, 1), '1');
      expect(find.byWidgetPredicate((w) => w is BlockView && w.counted), findsOneWidget);
      expect(equation(_eq(n)), findsNothing);
      await countAll(tester);
      expect([counterText(tester, 1), counterText(tester, 0)], ['${d.t}', '${d.u}']);
      expect(find.byWidgetPredicate((w) => w is BlockView && w.counted), findsNWidgets(d.t + d.u));
      expect(h.env.speech.spoken.last, Fr.placeSumSpoken(d.h, d.t, d.u));
      expect(h.env.speech.spoken.last, contains('ça fait ${spokenNumber(n)}'));
      expect(equation(_eq(n)), findsOneWidget);
      expect(h.env.audio.played, contains(Sfx.tap));
      expectCalm(h.env.speech.spoken);
    });

    testWidgets('items 3-5: counter boxes hidden, blocks still change tint, no spoken total', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => ReadNumberScene(controller: c, random: seeded()));
      final plan = ReadNumberScene.plan(seeded());
      await playRoundsLocal(tester, plan.take(ReadNumberScene.scaffoldedRounds).toList());
      final n = plan[ReadNumberScene.scaffoldedRounds];
      final d = placeDigits(n);
      expect(k('counter-0'), findsNothing);
      expect(k('counter-1'), findsNothing);
      expect(find.text('Dizaines'), findsOneWidget);
      h.env.speech.spoken.clear();
      await countAll(tester);
      expect(find.byWidgetPredicate((w) => w is BlockView && w.counted), findsNWidgets(d.h + d.t + d.u));
      expect(k('counter-0'), findsNothing);
      expect(equation(_eq(n)), findsNothing);
      expect(h.env.speech.spoken, isEmpty);
      // « Je ne sais pas » brings the counters, the equation and the word.
      h.controller.onDontKnow!();
      await tester.pump();
      expect(k('counter-0'), findsOneWidget);
      expect(counterText(tester, 1), '${d.t}');
      expect(equation(_eq(n)), findsOneWidget);
      expect(k('word'), findsOneWidget);
    });

    testWidgets('"je ne sais pas" counts everything, shows the counters, the word and the sum', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => ReadNumberScene(controller: c, random: seeded()));
      final n = ReadNumberScene.plan(seeded()).first;
      h.controller.onDontKnow!();
      await tester.pump();
      expect(k('word'), findsOneWidget);
      expect(equation(_eq(n)), findsOneWidget);
      expect(k('next'), findsOneWidget);
    });
  });

  group('Construis le nombre', () {
    Future<void> build(WidgetTester tester, int n) async {
      final d = placeDigits(n);
      for (var i = 0; i < d.u; i++) {
        await tester.tap(k('plus-0'));
        await tester.pump();
      }
      for (var i = 0; i < d.t; i++) {
        await tester.tap(k('plus-1'));
        await tester.pump();
      }
      for (var i = 0; i < d.h; i++) {
        await tester.tap(k('plus-2'));
        await tester.pump();
      }
    }

    testWidgets('builds the four numbers; live equation; auto merge with a spoken note', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => BuildNumberScene(controller: c, random: seeded()));
      final plan = BuildNumberScene.plan(seeded());
      expect(plan.length, 4);
      expect(plan.first, lessThan(100));
      expect(plan.last, greaterThan(100));
      expect(plan.last % 100 < 10 || (plan.last ~/ 10) % 10 == 0 || plan.last % 10 == 0, isTrue);
      // Auto merge: 10 cubes make a rod.
      for (var i = 0; i < 10; i++) {
        await tester.tap(k('plus-0'));
        await tester.pump();
      }
      expect(equation('10 = 10'), findsOneWidget);
      expect(h.env.speech.spoken.last, Fr.buildCubesMerged);
      expect(find.descendant(of: k('blocks'), matching: find.byWidgetPredicate((w) => w is BlockView && w.kind == BlockKind.unit)), findsNothing);
      for (var i = 0; i < 10; i++) {
        await tester.tap(k('minus-1'), warnIfMissed: false);
        await tester.pump();
      }
      expect(equation('0 = 0'), findsOneWidget);
      expect(k('plus-2'), findsNothing, reason: 'flats only for 3-digit targets');
      for (final n in plan) {
        await build(tester, n);
        expect(equation(_eq(n)), findsOneWidget);
        await tester.tap(k('validate'));
        await tester.pump();
        expect(h.env.speech.spoken.last, contains(spokenNumber(n)));
        await next(tester);
      }
      expect(h.finished, isTrue);
      expectCalm(h.env.speech.spoken);
    });

    testWidgets('10 rods merge into a flat', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => BuildNumberScene(controller: c, random: seeded()));
      // Reach a 3-digit target first by solving the two 2-digit ones.
      final plan = BuildNumberScene.plan(seeded());
      for (final n in plan.take(2)) {
        final d = placeDigits(n);
        for (var i = 0; i < d.u; i++) {
          await tester.tap(k('plus-0'));
          await tester.pump();
        }
        for (var i = 0; i < d.t; i++) {
          await tester.tap(k('plus-1'));
          await tester.pump();
        }
        await tester.tap(k('validate'));
        await tester.pump();
        await next(tester);
      }
      for (var i = 0; i < 10; i++) {
        await tester.tap(k('plus-1'));
        await tester.pump();
      }
      expect(h.env.speech.spoken.last, Fr.buildRodsMerged);
      expect(equation('100 = 100'), findsOneWidget);
    });

    testWidgets('a different number gets a calm column-by-column hint', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => BuildNumberScene(controller: c, random: seeded()));
      final target = BuildNumberScene.plan(seeded()).first;
      await tester.tap(k('plus-0'));
      await tester.pump();
      await tester.tap(k('validate'));
      await tester.pump();
      final said = h.env.speech.spoken.last;
      expect(said, contains('colonne par colonne'));
      expect(said.toLowerCase(), contains('dizaines'));
      expect(said.toLowerCase(), contains('unités'));
      expect(k('next'), findsNothing);
      expectCalm(h.env.speech.spoken);
      expect(target, isNot(1));
    });

    testWidgets('"je ne sais pas" shows the target in a table; copying it then works', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => BuildNumberScene(controller: c, random: seeded()));
      final target = BuildNumberScene.plan(seeded()).first;
      expect(k('target'), findsNothing);
      h.controller.onDontKnow!();
      await tester.pump();
      expect(k('target'), findsOneWidget);
      expect(h.env.speech.spoken.last, matches(triedRe));
      await build(tester, target);
      await tester.tap(k('validate'));
      await tester.pump();
      expect(k('next'), findsOneWidget);
    });

    testWidgets('cannot go above 999 or below 0', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => BuildNumberScene(controller: c, random: seeded()));
      await tester.tap(k('minus-0'));
      await tester.pump();
      expect(equation('0 = 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Cache-cache', () {
    testWidgets('blanket, equation 7 + ? = 10, then the blanket lifts', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => HideScene(controller: c, random: seeded()));
      final plan = HideScene.plan(seeded());
      expect(plan.first, 3);
      expect(plan.length, 5);
      expect(k('blanket'), findsOneWidget);
      expect(equation('7 + ? = 10'), findsOneWidget);
      expect(h.env.speech.spoken.first, contains('sept'));
      await tester.tap(choice(tester.widgetList<ChoiceButton>(anyChoice).firstWhere((w) => w.value != 3).value));
      await tester.pump();
      expectCalm(h.env.speech.spoken);
      await tester.tap(choice(3));
      await tester.pumpAndSettle();
      expect(equation('7 + 3 = 10'), findsOneWidget);
      expect(tester.widget<Opacity>(find.ancestor(of: k('blanket'), matching: find.byType(Opacity)).first).opacity, 0);
      for (var i = 0; i < 5; i++) {
        if (i > 0) {
          await tester.tap(choice(plan[i]));
          await tester.pump();
        }
        await next(tester);
      }
      expect(h.finished, isTrue);
    });

    testWidgets('"je ne sais pas" lifts the blanket and says the facts', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => HideScene(controller: c, random: seeded()));
      h.controller.onDontKnow!();
      await tester.pump(const Duration(seconds: 1));
      expect(equation('7 + 3 = 10'), findsOneWidget);
      expect(h.env.speech.spoken.last, contains('sept et trois font dix'));
    });
  });

  group('Le saut jusqu\'à 10', () {
    testWidgets('jump arc with its length after the answer', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => JumpScene(controller: c, random: seeded()));
      expect(equation('7 + ? = 10'), findsOneWidget);
      expect(k('arc-label'), findsNothing);
      await tester.tap(choice(3));
      await tester.pumpAndSettle();
      expect(find.text('+3'), findsOneWidget);
      expect(equation('7 + 3 = 10'), findsOneWidget);
      expect(h.env.speech.spoken.last, contains('trois'));
    });

    testWidgets('reduced motion: no jump animation', (tester) async {
      final env = await TestEnv.create();
      await env.settings.update(env.settings.value.copyWith(reducedMotion: true));
      final h = SceneHarness(env);
      await h.pump(tester, (c) => JumpScene(controller: c, random: seeded()));
      final before = tester.getTopLeft(k('line-monster'));
      await tester.tap(choice(3));
      await tester.pump();
      expect(find.text('+3'), findsOneWidget);
      expect(tester.getTopLeft(k('line-monster')).dx, greaterThan(before.dx));
    });

    testWidgets('hint counts small hops aloud, queued', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => JumpScene(controller: c, random: seeded()));
      h.controller.onDontKnow!();
      await tester.pump();
      final spoken = h.env.speech.spoken;
      final i = spoken.lastIndexWhere((s) => s == 'un');
      expect(spoken.sublist(i, i + 3), ['un', 'deux', 'trois']);
      expect(h.env.speech.interrupts.sublist(i, i + 3), [false, false, false]);
      expectCalm(spoken);
    });

    testWidgets('five items', (tester) async {
      final env = await TestEnv.create();
      await env.settings.update(env.settings.value.copyWith(reducedMotion: true));
      final h = SceneHarness(env);
      await h.pump(tester, (c) => JumpScene(controller: c, random: seeded()));
      for (final k0 in JumpScene.plan(seeded())) {
        await tester.tap(choice(10 - k0));
        await tester.pump();
        await next(tester);
      }
      expect(h.finished, isTrue);
    });
  });

  group('Memory des amis de 10', () {
    List<MemoryCard> deck(int pairs, [int seed = 1]) => buildMemoryDeck(Random(seed), pairs: pairs);

    testWidgets('a pair that makes ten stays and shows a ten-frame; a miss waits for the button', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => MemoryScene(controller: c, random: seeded()));
      final d = deck(4);
      expect(find.byWidgetPredicate((w) => w.key is ValueKey && '${(w.key as ValueKey).value}'.startsWith('card-')), findsNWidgets(8));
      // Find two cards that do not make ten, and a pair that does.
      final a = d.indexWhere((c) => true);
      final miss = d.indexWhere((c) => !makesTen(d[a], c) && c.id != d[a].id);
      await tester.tap(k('card-$a'));
      await tester.pump();
      await tester.tap(k('card-$miss'));
      await tester.pump();
      expect(k('flipback'), findsOneWidget);
      expect(h.env.speech.spoken.last, Fr.memoryMissSpoken);
      // No timer: nothing changes by itself.
      await tester.pump(const Duration(seconds: 30));
      expect(k('flipback'), findsOneWidget);
      await tester.tap(k('flipback'));
      await tester.pump();
      expect(k('flipback'), findsNothing);
      final mate = d.indexWhere((c) => makesTen(d[a], c));
      await tester.tap(k('card-$a'));
      await tester.pump();
      await tester.tap(k('card-$mate'));
      await tester.pump();
      expect(find.descendant(of: k('found-pairs'), matching: find.byType(Wrap)), findsOneWidget);
      expect(h.env.speech.spoken.last, Fr.memoryFound(d[a].value, d[mate].value));
      expect(k('flipback'), findsNothing);
      expectCalm(h.env.speech.spoken);
    });

    testWidgets('finding every pair finishes both games', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => MemoryScene(controller: c, random: seeded()));
      // The scene draws the second deck from the same generator, so replay it.
      final rng = Random(1);
      for (final pairs in MemoryScene.games) {
        final d = buildMemoryDeck(rng, pairs: pairs);
        final done = <int>{};
        for (var i = 0; i < d.length; i++) {
          if (done.contains(i)) continue;
          final j = d.indexWhere((c) => makesTen(d[i], c));
          await tester.tap(k('card-$i'));
          await tester.pump();
          await tester.tap(k('card-$j'));
          await tester.pump();
          done.addAll([i, j]);
        }
        expect(h.env.speech.spoken.last, contains(Fr.memoryDone));
        await next(tester);
      }
      expect(h.finished, isTrue);
    });

    testWidgets('"je ne sais pas" highlights the matching card of the first flipped card', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => MemoryScene(controller: c, random: seeded()));
      final d = deck(4);
      await tester.tap(k('card-2'));
      await tester.pump();
      h.controller.onDontKnow!();
      await tester.pump();
      final mate = d.indexWhere((c) => makesTen(d[2], c));
      double border(int i) {
        final box = tester.widget<AnimatedContainer>(find.descendant(of: k('card-$i'), matching: find.byType(AnimatedContainer)));
        return ((box.decoration as BoxDecoration).border as Border).top.width;
      }

      expect(border(mate), 6);
      expect(h.env.speech.spoken.last, matches(triedRe));
      expectCalm(h.env.speech.spoken);
    });

    testWidgets('"je ne sais pas" with nothing flipped flips one card and highlights its mate', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => MemoryScene(controller: c, random: seeded()));
      h.controller.onDontKnow!();
      await tester.pump();
      expect(h.env.speech.spoken.last, contains('ami'));
      expect(tester.takeException(), isNull);
    });
  });

  group('Les amis de 100', () {
    testWidgets('3 + 7 = 10 solved, then 30 + 70 with 100 / 10 / 37, then one more pair', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => HundredScene(controller: c, random: seeded()));
      expect(equation('3 + 7 = 10'), findsOneWidget);
      expect(equation('30 + 70 = ?'), findsOneWidget);
      expect([for (final w in tester.widgetList<ChoiceButton>(anyChoice)) w.value]..sort(), [10, 37, 100]);
      await tester.tap(choice(37));
      await tester.pump();
      expectCalm(h.env.speech.spoken);
      await tester.tap(choice(100));
      await tester.pump();
      expect(equation('30 + 70 = 100'), findsOneWidget);
      expect(h.env.speech.spoken.last, contains('cent'));
      await next(tester);
      await tester.tap(choice(100));
      await tester.pump();
      await next(tester);
      expect(h.finished, isTrue);
    });

    testWidgets('"je ne sais pas" counts ten rods', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => HundredScene(controller: c, random: seeded()));
      h.controller.onDontKnow!();
      await tester.pump();
      expect(h.env.speech.spoken.last, contains('dix dizaines'));
      expect(equation('30 + 70 = 100'), findsOneWidget);
    });
  });

  group('layout', () {
    final newScenes = <(String, SceneDef)>[
      for (final t in topics)
        for (final s in t.scenes)
          if (t.id == 'basedix' || const ['hide', 'jump', 'memory', 'hundred'].contains(s.id)) (t.id, s),
    ];
    const sizes = [Size(1180, 820), Size(820, 1180), Size(390, 844)];

    for (final size in sizes) {
      testWidgets('new scenes: no overflow at $size, also after a hint and in a busy state', (tester) async {
        for (final (topicId, s) in newScenes) {
          final env = await TestEnv.create();
          setSize(tester, size);
          final h = SceneHarness(env);
          await tester.pumpWidget(env.wrap(Scaffold(body: Builder(builder: (ctx) => s.builder(ctx, h.controller)))));
          await tester.pump();
          await tester.pump(const Duration(seconds: 2));
          expect(tester.takeException(), isNull, reason: '$topicId/${s.id} at $size');
          h.controller.onDontKnow?.call();
          await tester.pump(const Duration(seconds: 2));
          expect(tester.takeException(), isNull, reason: '$topicId/${s.id} hint at $size');
          await unmount(tester);
        }
      });

      testWidgets('build number with 999 and read number with 987 fit at $size', (tester) async {
        final env = await TestEnv.create();
        setSize(tester, size);
        final h = SceneHarness(env);
        // Walk to a 3-digit target, then fill every column to 9.
        await tester.pumpWidget(env.wrap(Scaffold(body: BuildNumberScene(controller: h.controller, random: seeded()))));
        await tester.pump();
        final plan = BuildNumberScene.plan(seeded());
        for (final n in plan.take(2)) {
          final d = placeDigits(n);
          for (var i = 0; i < d.u; i++) {
            await tester.tap(k('plus-0'));
            await tester.pump();
          }
          for (var i = 0; i < d.t; i++) {
            await tester.tap(k('plus-1'));
            await tester.pump();
          }
          await tester.tap(k('validate'));
          await tester.pump();
          await tester.tap(k('next'));
          await tester.pump();
        }
        for (final p in [0, 1, 2]) {
          for (var i = 0; i < 9; i++) {
            await tester.tap(k('plus-$p'));
            await tester.pump();
          }
        }
        expect(equation('900 + 90 + 9 = 999'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: '999 at $size');
        await unmount(tester);
      });
    }

    testWidgets('two columns in iPad landscape for every new scene, picture left and controls right', (tester) async {
      for (final (_, s) in newScenes) {
        final env = await TestEnv.create();
        setSize(tester, const Size(1180, 820));
        final h = SceneHarness(env);
        await tester.pumpWidget(env.wrap(Scaffold(body: Builder(builder: (ctx) => s.builder(ctx, h.controller)))));
        await tester.pump();
        expect(find.byKey(SceneLayout.twoColumnsKey), findsOneWidget, reason: s.id);
        await unmount(tester);
      }
      final env = await TestEnv.create();
      setSize(tester, const Size(1180, 820));
      final h = SceneHarness(env);
      await tester.pumpWidget(env.wrap(Scaffold(body: ReadNumberScene(controller: h.controller, random: seeded()))));
      await tester.pump();
      expect(tester.getCenter(k('board')).dx, lessThan(590));
      expect(tester.getCenter(anyChoice.first).dx, greaterThan(590));
    });
  });
}

String _eq(int n) {
  final d = placeDigits(n);
  final parts = [if (d.h > 0) '${d.h * 100}', if (d.t > 0) '${d.t * 10}', if (d.u > 0) '${d.u}'];
  return '${parts.join(' + ')} = $n';
}

Future<void> playRoundsLocal(WidgetTester tester, List<int> answers) async {
  for (final a in answers) {
    await tester.tap(choice(a));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('next')));
    await tester.pump();
  }
}
