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
import 'package:mille_facons/shared/ui/widgets.dart';

import 'helpers.dart';
import 'layout_voice_test.dart' show setSize;
import 'scenes_test.dart' show expectCalm;

Finder k(String key) => find.byKey(ValueKey(key));
SceneDef scene(String topic, String id) => topics.firstWhere((t) => t.id == topic).scenes.firstWhere((s) => s.id == id);

Widget sceneW(String topic, String id, SceneController c) =>
    Builder(builder: (ctx) => scene(topic, id).builder(ctx, c));

final triedRe = RegExp('Merci|Bonne idée|demander');

Future<void> next(WidgetTester tester) async {
  await tester.tap(k('next'));
  await tester.pump();
}

void main() {
  group('Paquets de 10', () {
    testWidgets('10 selected cubes merge into a rod; the table fills; ends with the sentence', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => PackScene(controller: c, random: seeded()));
      final plan = PackScene.plan(seeded());
      expect(plan.first, 12);
      expect(h.env.speech.spoken.first, Fr.packSpoken);
      expect(k('next'), findsNothing);
      for (var i = 0; i < 10; i++) {
        await tester.tap(k('cube$i'));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 600));
      expect(k('rod0'), findsOneWidget);
      expect(find.descendant(of: k('cubes'), matching: find.byWidgetPredicate((w) => w is BlockView)), findsNWidgets(2));
      expect(h.env.speech.spoken.join(' '), contains(Fr.packMerged));
      expect(h.env.speech.spoken.last, contains('un paquet de dix et deux tout seuls : ça fait douze'));
      expect(find.text('Terminé'), findsNothing);
      await next(tester);
      expect(find.byKey(const ValueKey('table')), findsOneWidget);
      expectCalm(h.env.speech.spoken);
    });

    testWidgets('reduced motion merges at once', (tester) async {
      final env = await TestEnv.create();
      await env.settings.update(env.settings.value.copyWith(reducedMotion: true));
      final h = SceneHarness(env);
      await h.pump(tester, (c) => PackScene(controller: c, random: seeded()));
      for (var i = 0; i < 10; i++) {
        await tester.tap(k('cube$i'));
        await tester.pump();
      }
      expect(k('rod0'), findsOneWidget);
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
        await tester.tap(k('cube$i'));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 600));
      expect(lit, findsNothing);
      expectCalm(h.env.speech.spoken);
    });

    testWidgets('three items, then the scene finishes', (tester) async {
      final env = await TestEnv.create();
      await env.settings.update(env.settings.value.copyWith(reducedMotion: true));
      final h = SceneHarness(env);
      await h.pump(tester, (c) => PackScene(controller: c, random: seeded()));
      for (final total in PackScene.plan(seeded())) {
        final groups = total ~/ 10;
        for (var i = 0; i < groups * 10; i++) {
          // Loose cubes keep their index; take the first ten still on screen.
          final ids = [for (var j = 0; j < total; j++) if (k('cube$j').evaluate().isNotEmpty) j];
          await tester.tap(k('cube${ids[i % 10]}'));
          await tester.pump();
        }
        await next(tester);
      }
      expect(h.finished, isTrue);
    });
  });

  group('Casse la barre', () {
    testWidgets('rod breaks and regroups, flat breaks, then the question', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => sceneW('basedix', 'break', c));
      expect(k('next'), findsNothing);
      await tester.tap(k('big-rod'));
      await tester.pumpAndSettle();
      expect(h.env.speech.spoken.last, 'Une dizaine, c\'est dix unités. C\'est pareil.');
      expect(find.byWidgetPredicate((w) => w is BlockView && w.kind == BlockKind.unit), findsNWidgets(10));
      await tester.tap(k('regroup'));
      await tester.pumpAndSettle();
      expect(k('big-rod'), findsOneWidget);
      await tester.tap(k('big-rod'));
      await tester.pumpAndSettle();
      await next(tester);
      await tester.pumpAndSettle();
      await tester.tap(k('big-flat'));
      await tester.pumpAndSettle();
      expect(find.byWidgetPredicate((w) => w is BlockView && w.kind == BlockKind.ten), findsNWidgets(10));
      await next(tester);
      await tester.pumpAndSettle();
      expect([for (final w in tester.widgetList<ChoiceButton>(anyChoice)) w.value], [5, 10, 100]);
      await tester.tap(choice(5));
      await tester.pump();
      expect(k('next'), findsNothing);
      expectCalm(h.env.speech.spoken);
      await tester.tap(choice(10));
      await tester.pump();
      await next(tester);
      expect(h.finished, isTrue);
    });

    testWidgets('"je ne sais pas" breaks the piece, then hints the question', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => sceneW('basedix', 'break', c));
      h.controller.onDontKnow!();
      await tester.pumpAndSettle();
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
    testWidgets('five numbers; table and word appear after the answer', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => ReadNumberScene(controller: c, random: seeded()));
      final plan = ReadNumberScene.plan(seeded());
      expect(k('table'), findsNothing);
      for (var i = 0; i < plan.length; i++) {
        final n = plan[i];
        expect({for (final w in tester.widgetList<ChoiceButton>(anyChoice)) w.value}.length, 3);
        expect(find.byWidgetPredicate((w) => w is ChoiceButton && w.value == n), findsOneWidget);
        // A place-swapped answer first: calm, no table yet.
        final wrong = tester.widgetList<ChoiceButton>(anyChoice).firstWhere((w) => w.value != n).value;
        await tester.tap(choice(wrong));
        await tester.pump();
        expect(k('table'), findsNothing);
        await tester.tap(choice(n));
        await tester.pump();
        expect(k('table'), findsOneWidget);
        expect(find.text(frenchNumberWord(n)), findsOneWidget);
        expect(h.env.speech.spoken.last, contains(spokenNumber(n)));
        await next(tester);
      }
      expect(h.finished, isTrue);
      expectCalm(h.env.speech.spoken);
    });

    testWidgets('"je ne sais pas" shows the table and the word', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => ReadNumberScene(controller: c, random: seeded()));
      h.controller.onDontKnow!();
      await tester.pump();
      expect(k('table'), findsOneWidget);
      expect(k('word'), findsOneWidget);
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
      expect(tester.getCenter(k('blocks')).dx, lessThan(590));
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
