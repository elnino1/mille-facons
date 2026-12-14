import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mille_facons/math/answer_choices.dart';
import 'package:mille_facons/math/decomposition.dart';
import 'package:mille_facons/math/number_words.dart';
import 'package:mille_facons/math/representations/dice_pattern.dart';
import 'package:mille_facons/math/representations/digit_word.dart';
import 'package:mille_facons/math/representations/hands_view.dart';
import 'package:mille_facons/math/representations/part_whole_bar.dart';
import 'package:mille_facons/math/representations/ten_frame.dart';
import 'package:mille_facons/math/scenes/count_on_scene.dart';
import 'package:mille_facons/math/scenes/doubles_scene.dart';
import 'package:mille_facons/math/scenes/fill_frame_scene.dart';
import 'package:mille_facons/math/scenes/friends_of_ten_scene.dart';
import 'package:mille_facons/math/scenes/i_see_scene.dart';
import 'package:mille_facons/math/scenes/linked_view_scene.dart';
import 'package:mille_facons/math/scenes/two_hands_scene.dart';
import 'package:mille_facons/math/topics.dart';
import 'package:mille_facons/shared/ui/widgets.dart';

import 'helpers.dart';

const _judgement = ['non', 'faux', 'erreur', 'raté', 'perdu'];

void expectCalm(List<String> spoken) {
  for (final s in spoken) {
    final words = s.toLowerCase().split(RegExp(r'[^a-zàâçéèêëîïôûùüÿœ]+'));
    for (final w in _judgement) {
      expect(words.contains(w), isFalse, reason: 'judgement word "$w" in: $s');
    }
  }
}

/// Answers every round with the correct value and goes to the next one.
Future<void> playRounds(WidgetTester tester, List<int> answers) async {
  for (final a in answers) {
    await tester.tap(choice(a));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('next')));
    await tester.pump();
  }
}

void main() {
  testWidgets('every topic scene builds', (tester) async {
    for (final topic in topics) {
      for (final scene in topic.scenes) {
        final env = await TestEnv.create();
        final h = SceneHarness(env);
        await h.pump(tester, (c) => Builder(builder: (ctx) => scene.builder(ctx, c)));
        expect(tester.takeException(), isNull, reason: '${topic.id}/${scene.id}');
        await tester.pump(const Duration(seconds: 3));
        await unmount(tester);
      }
    }
  });

  testWidgets('topics: 3 topics, 17 scenes, distinct rewards', (tester) async {
    expect(topics.length, 3);
    expect(topics.fold<int>(0, (n, t) => n + t.scenes.length), 17);
    final rewards = [for (final t in topics) for (final s in t.scenes) s.reward];
    expect(rewards.toSet().length, rewards.length);
  });

  group('linked view', () {
    testWidgets('+ and - update every representation and the voice', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => LinkedViewScene(controller: c));
      expect(tester.widget<DicePattern>(find.byType(DicePattern)).value, 3);
      await tester.tap(find.byKey(const ValueKey('plus')));
      await tester.pump();
      expect(tester.widget<DicePattern>(find.byType(DicePattern)).value, 4);
      expect(tester.widget<TenFrame>(find.byType(TenFrame)).filled.length, 4);
      expect(tester.widget<HandsView>(find.byType(HandsView)).leftUp, 4);
      expect(find.text('quatre'), findsOneWidget);
      expect(h.env.speech.spoken.last, 'quatre');
      await tester.tap(find.byKey(const ValueKey('minus')));
      await tester.pump();
      expect(h.env.speech.spoken.last, 'trois');
    });

    testWidgets('bounds 0..20; above 10 it is "10 et n"', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => LinkedViewScene(controller: c));
      for (var i = 0; i < 7; i++) {
        await tester.tap(find.byKey(const ValueKey('plus')));
        await tester.pump();
      }
      expect(tester.widget<DicePattern>(find.byType(DicePattern)).value, 10);
      expect(find.text('dix'), findsOneWidget);
      expect(find.byType(DoubleTenFrame), findsNothing);
      await tester.tap(find.byKey(const ValueKey('plus')));
      await tester.pump();
      // 11: dice replaced by "10 + 1", two ten-frames, ten fingers + 1.
      expect(find.byType(DicePattern), findsNothing);
      expect(find.byKey(const ValueKey('ten-plus')), findsOneWidget);
      expect(find.byKey(const ValueKey('ten-fingers')), findsOneWidget);
      expect(find.text('10 doigts + 1'), findsOneWidget);
      expect(tester.widget<DoubleTenFrame>(find.byType(DoubleTenFrame)).value, 11);
      expect(h.env.speech.spoken.last, 'onze, c\'est dix et un');
      for (var i = 0; i < 12; i++) {
        await tester.tap(find.byKey(const ValueKey('plus')), warnIfMissed: false);
        await tester.pump();
      }
      expect(tester.widget<DoubleTenFrame>(find.byType(DoubleTenFrame)).value, 20);
      expect(find.text('vingt'), findsOneWidget);
      // Going back below 11 restores the classic representations.
      for (var i = 0; i < 10; i++) {
        await tester.tap(find.byKey(const ValueKey('minus')));
        await tester.pump();
      }
      expect(tester.widget<DicePattern>(find.byType(DicePattern)).value, 10);
    });

    testWidgets('digits carry no shape mark under them (unless asked for)', (tester) async {
      Finder marks() => find.byWidgetPredicate((w) => w is SizedBox && w.height == 36);
      await tester.pumpWidget(const MaterialApp(home: DigitWord(value: 12)));
      expect(marks(), findsNothing);
      await tester.pumpWidget(const MaterialApp(home: DigitWord(value: 12, showShapeMarks: true)));
      expect(marks(), findsNWidgets(2));
    });

    testWidgets('finish button appears after a few changes', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => LinkedViewScene(controller: c));
      expect(find.byKey(const ValueKey('done')), findsNothing);
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(const ValueKey('plus')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const ValueKey('done')));
      expect(h.finished, isTrue);
    });
  });

  group('I see', () {
    testWidgets('pattern is covered after ~2 s, "revoir" shows it again', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => ISeeScene(controller: c, random: seeded()));
      expect(find.byType(DicePattern), findsOneWidget);
      expect(find.byKey(const ValueKey('cover')), findsNothing);
      await tester.pump(seeDuration + const Duration(milliseconds: 100));
      expect(find.byType(DicePattern), findsNothing);
      expect(find.byKey(const ValueKey('cover')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('replay')));
      await tester.pump();
      expect(find.byType(DicePattern), findsOneWidget);
      await tester.pump(seeDuration + const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('cover')), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('wrong answer: calm explanation and a new try; then success', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => ISeeScene(controller: c, random: seeded()));
      final values = ISeeScene.planValues(seeded());
      final answer = values.first;
      final wrong = tester.widgetList<ChoiceButton>(anyChoice).map((w) => w.value).firstWhere((v) => v != answer);
      await tester.tap(choice(wrong));
      await tester.pump();
      // decomposition is displayed on the pattern, not a "wrong" message
      expect(find.byKey(const ValueKey('equation')), findsOneWidget);
      expect(find.byKey(const ValueKey('next')), findsNothing);
      await tester.tap(choice(answer));
      await tester.pump();
      expect(find.byKey(const ValueKey('next')), findsOneWidget);
      expectCalm(h.env.speech.spoken);
      await unmount(tester);
    });

    testWidgets('"je ne sais pas" shows the decomposition and still earns progress', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => ISeeScene(controller: c, random: seeded()));
      expect(h.controller.onDontKnow, isNotNull);
      h.controller.onDontKnow!();
      await tester.pump();
      final v = ISeeScene.planValues(seeded()).first;
      final (a, b) = decompose(v);
      expect(equation(b == 0 ? '$v' : '$v = $a et $b'), findsOneWidget);
      expect(find.byKey(const ValueKey('next')), findsOneWidget);
      expect(h.env.speech.spoken.last, contains('c\'est'));
      expectCalm(h.env.speech.spoken);
      await unmount(tester);
    });

    testWidgets('a full run ends the scene', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => ISeeScene(controller: c, random: seeded()));
      await playRounds(tester, ISeeScene.planValues(seeded()));
      expect(h.finished, isTrue);
      await unmount(tester);
    });
  });

  group('count on', () {
    testWidgets('tapping counters counts from the box number, then asks the total', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => CountOnScene(controller: c, random: seeded()));
      final (box, loose) = CountOnScene.plan(seeded()).first;
      expect(box, 5);
      expect(loose, 1);
      await tester.tap(find.byKey(const ValueKey('counter0')));
      await tester.pump();
      expect(h.env.speech.spoken.last, contains('six'));
      expect(h.env.speech.spoken.last, contains('Choisis'));
      expect(equation('5 + 1 = ?'), findsOneWidget);
      await tester.tap(choice(6));
      await tester.pump();
      expect(h.env.speech.spoken.last, contains('cinq'));
      expect(h.env.speech.spoken.any((s) => s.contains('on part de cinq')), isTrue);
      expectCalm(h.env.speech.spoken);
    });

    testWidgets('"je ne sais pas" keeps the box closed and counts from N', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => CountOnScene(controller: c, random: seeded()));
      h.controller.onDontKnow!();
      await tester.pump();
      expect(h.env.speech.spoken.last, contains('La boîte reste fermée'));
      expect(h.env.speech.spoken.last, contains('six'));
      expect(find.byKey(const ValueKey('next')), findsOneWidget);
    });

    testWidgets('a full run ends the scene', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => CountOnScene(controller: c, random: seeded()));
      for (final (box, loose) in CountOnScene.plan(seeded())) {
        for (var i = 0; i < loose; i++) {
          await tester.tap(find.byKey(ValueKey('counter$i')));
          await tester.pump();
        }
        await tester.tap(choice(box + loose));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('next')));
        await tester.pump();
      }
      expect(h.finished, isTrue);
    });
  });

  group('doubles', () {
    testWidgets('mirrored hands and ten-frame rows; full run', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => DoublesScene(controller: c, random: seeded()));
      final hands = tester.widget<HandsView>(find.byType(HandsView));
      expect(hands.leftUp, hands.rightUp);
      final frame = tester.widget<TenFrame>(find.byType(TenFrame));
      expect(frame.filled.length, frame.accent.length);
      await playRounds(tester, [for (final n in DoublesScene.plan(seeded())) 2 * n]);
      expect(h.finished, isTrue);
      expectCalm(h.env.speech.spoken);
    });

    testWidgets('wrong total is explained calmly', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => DoublesScene(controller: c, random: seeded()));
      // First round is 1 + 1: pick any choice that is not 2 (choices are random).
      final wrong = tester.widgetList<ChoiceButton>(anyChoice).map((w) => w.value).firstWhere((v) => v != 2);
      await tester.tap(choice(wrong));
      await tester.pump();
      expectCalm(h.env.speech.spoken);
      expect(find.byKey(const ValueKey('next')), findsNothing);
    });
  });

  group('fill the frame', () {
    testWidgets('tapping empty cells completes the frame and states the fact', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => FillFrameScene(controller: c, random: seeded()));
      final rect = tester.getRect(find.byType(TenFrame));
      await tester.tapAt(Offset(rect.right - rect.width / 10, rect.top + rect.height * 0.75));
      await tester.pump();
      expect(find.byKey(const ValueKey('next')), findsOneWidget);
      expect(h.env.speech.spoken.last, contains('neuf et un font dix'));
      expect(find.text('9 et 1 font 10'), findsOneWidget);
      expect(equation('9 + 1 = 10'), findsOneWidget);
    });

    testWidgets('hint shows numbers in empty cells; a second hint fills them', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => FillFrameScene(controller: c, random: seeded()));
      h.controller.onDontKnow!();
      await tester.pump();
      expect(tester.widget<TenFrame>(find.byType(TenFrame)).labels, isNotEmpty);
      h.controller.onDontKnow!();
      await tester.pump();
      expect(find.byKey(const ValueKey('next')), findsOneWidget);
    });

    testWidgets('a full run ends the scene', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => FillFrameScene(controller: c, random: seeded()));
      final plan = FillFrameScene.plan(seeded());
      for (var round = 0; round < plan.length; round++) {
        final frame = tester.widget<TenFrame>(find.byType(TenFrame));
        for (var i = plan[round]; i < 10; i++) {
          frame.onCellTap!(i);
          await tester.pump();
        }
        await tester.tap(find.byKey(const ValueKey('next')));
        await tester.pump();
      }
      expect(h.finished, isTrue);
    });
  });

  group('two hands', () {
    testWidgets('fingers up = k, child picks the lowered ones; full run', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => TwoHandsScene(controller: c, random: seeded()));
      final plan = TwoHandsScene.plan(seeded());
      final hands = tester.widget<HandsView>(find.byType(HandsView));
      expect(hands.leftUp + hands.rightUp, plan.first);
      await playRounds(tester, [for (final k in plan) 10 - k]);
      expect(h.finished, isTrue);
      expectCalm(h.env.speech.spoken);
    });

    testWidgets('hint shows the missing fingers as ghosts and counts them aloud', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => TwoHandsScene(controller: c, random: seeded()));
      final k = TwoHandsScene.plan(seeded()).first;
      expect(tester.widget<HandsView>(find.byType(HandsView)).ghostMissing, isFalse);
      expect(equation('$k + ? = 10'), findsOneWidget);
      h.controller.onDontKnow!();
      await tester.pump();
      expect(tester.widget<HandsView>(find.byType(HandsView)).ghostMissing, isTrue);
      expect(equation('$k + ${10 - k} = 10'), findsOneWidget);
      expect(h.env.speech.spoken, contains(spokenNumber(10 - k)));
      expectCalm(h.env.speech.spoken);
    });
  });

  group('friends of 10', () {
    testWidgets('bar, quiz, then all pairs, then finish', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => FriendsOfTenScene(controller: c, random: seeded()));
      final plan = FriendsOfTenScene.plan(seeded());
      final bar = tester.widget<PartWholeBar>(find.byType(PartWholeBar));
      expect(bar.whole, 10);
      expect(bar.partA, plan.first);
      await playRounds(tester, [for (final k in plan) 10 - k]);
      expect(h.finished, isFalse);
      expect(equation('1 + 9'), findsOneWidget);
      expect(equation('9 + 1'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('done')));
      expect(h.finished, isTrue);
      expectCalm(h.env.speech.spoken);
    });
  });

  group('friends of 10 unit cells', () {
    testWidgets('10 cells: known part filled, missing part outlined until the answer', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => FriendsOfTenScene(controller: c, random: seeded()));
      final k = FriendsOfTenScene.plan(seeded()).first;
      expect(find.byKey(const ValueKey('unit-cells')), findsOneWidget);
      expect(find.byKey(ValueKey('cell-0-full')), findsOneWidget);
      var full = 0;
      var empty = 0;
      for (var i = 0; i < 10; i++) {
        if (find.byKey(ValueKey('cell-$i-full')).evaluate().isNotEmpty) full++;
        if (find.byKey(ValueKey('cell-$i-empty')).evaluate().isNotEmpty) empty++;
      }
      expect((full, empty), (k, 10 - k));
      await tester.tap(choice(10 - k));
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        expect(find.byKey(ValueKey('cell-$i-full')), findsOneWidget);
      }
    });

    testWidgets('"je ne sais pas" fills the missing cells', (tester) async {
      final h = SceneHarness(await TestEnv.create());
      await h.pump(tester, (c) => FriendsOfTenScene(controller: c, random: seeded()));
      await tester.pump();
      h.controller.onDontKnow!();
      await tester.pump();
      expect(find.byKey(const ValueKey('cell-9-full')), findsOneWidget);
    });
  });

  test('choices helper stays usable from scenes', () {
    expect(generateChoices(5, min: 1, max: 9, random: Random(1)), contains(5));
  });
}
