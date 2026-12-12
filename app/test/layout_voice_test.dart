import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mille_facons/math/representations/hands_view.dart';
import 'package:mille_facons/math/scenes/scene_layout.dart';
import 'package:mille_facons/math/topics.dart';
import 'package:mille_facons/screens/home_screen.dart';
import 'package:mille_facons/screens/scene_player_screen.dart';
import 'package:mille_facons/shared/speech_service.dart';
import 'package:mille_facons/shared/ui/app_theme.dart';
import 'package:mille_facons/shared/ui/equation.dart';

import 'helpers.dart';

Future<void> openSettings(WidgetTester tester) async {
  final g = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('settings-gate'))));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1600));
  await g.up();
  await tester.pumpAndSettle();
}

void setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('equation widget', () {
    testWidgets('the unknown is a violet "?" in a soft rounded box, never red', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(body: Center(child: Equation([5, '+', null, '=', 10]))),
      ));
      expect(find.text('5'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      final box = tester.widget<Container>(find.byKey(const ValueKey('equation-unknown')));
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.questionSoft);
      expect(decoration.borderRadius, isNotNull);
      final q = tester.widget<Text>(find.text('?'));
      final color = q.style!.color!;
      expect(color, AppColors.question);
      expect(color.r, lessThan(color.b), reason: 'violet, not red');
      expect(color, isNot(AppColors.ink));
      // Numbers are bold and large, operators lighter and smaller.
      final five = tester.widget<Text>(find.text('5')).style!;
      final plus = tester.widget<Text>(find.text('+')).style!;
      expect(five.fontWeight, FontWeight.w800);
      expect(plus.fontWeight, FontWeight.w600);
      expect(plus.fontSize!, lessThan(five.fontSize!));
      expect(plus.color, AppColors.inkSoft);
    });

    testWidgets('plain text and semantics read naturally', (tester) async {
      const e = Equation([4, '+', null, '=', 10]);
      expect(e.plain, '4 + ? = 10');
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: e)));
      expect(find.bySemanticsLabel('4 plus combien égale 10'), findsOneWidget);
    });

    test('the app uses the bundled Nunito font, with its license', () {
      expect(buildAppTheme().textTheme.bodyMedium!.fontFamily, 'Nunito');
      expect(File('assets/fonts/OFL.txt').existsSync(), isTrue);
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('family: Nunito'));
      expect(pubspec, contains('assets/fonts/OFL.txt'));
    });

    testWidgets('friends of ten shows "5 + ? = 10" with a colored ?', (tester) async {
      final env = await TestEnv.create();
      useTabletSurface(tester);
      final topic = topics[1];
      final scene = topic.scenes.firstWhere((s) => s.id == 'friends');
      await tester.pumpWidget(env.wrap(ScenePlayerScreen(topic: topic, scene: scene)));
      await tester.pump();
      final eq = tester.widget<Equation>(find.byKey(const ValueKey('equation')));
      expect(eq.plain, '5 + ? = 10');
      expect(find.byKey(const ValueKey('equation-unknown')), findsOneWidget);
    });
  });

  group('two-column layout', () {
    Future<void> pumpScene(WidgetTester tester, SceneDef scene, Size size) async {
      setSize(tester, size);
      final env = await TestEnv.create();
      final h = SceneHarness(env);
      await tester.pumpWidget(env.wrap(Scaffold(body: Builder(builder: (ctx) => scene.builder(ctx, h.controller)))));
      await tester.pump();
    }

    for (final topic in topics) {
      for (final scene in topic.scenes) {
        testWidgets('${scene.id}: two columns in iPad landscape, stacked otherwise', (tester) async {
          await pumpScene(tester, scene, const Size(1180, 820));
          expect(find.byKey(SceneLayout.twoColumnsKey), findsOneWidget);
          expect(find.byKey(SceneLayout.stackedKey), findsNothing);
          for (final size in const [Size(820, 1180), Size(390, 844), Size(844, 390)]) {
            await pumpScene(tester, scene, size);
            expect(find.byKey(SceneLayout.stackedKey), findsOneWidget, reason: '$size');
            expect(find.byKey(SceneLayout.twoColumnsKey), findsNothing, reason: '$size');
          }
        });
      }
    }

    testWidgets('picture on the left, answers on the right', (tester) async {
      final scene = topics[0].scenes.firstWhere((s) => s.id == 'doubles');
      await pumpScene(tester, scene, const Size(1180, 820));
      final picture = tester.getCenter(find.byType(HandsView));
      final answer = tester.getCenter(anyChoice.first);
      final equationCenter = tester.getCenter(find.byKey(const ValueKey('equation')));
      expect(picture.dx, lessThan(590));
      expect(answer.dx, greaterThan(590));
      expect(equationCenter.dx, greaterThan(590), reason: 'the question sits with the answers');
      await pumpScene(tester, scene, const Size(820, 1180));
      expect(tester.getCenter(anyChoice.first).dy, greaterThan(tester.getCenter(find.byType(HandsView)).dy));
    });

    testWidgets('home: monster and goal on the left, topics on the right', (tester) async {
      final env = await TestEnv.create();
      setSize(tester, const Size(1180, 820));
      await tester.pumpWidget(env.wrap(const HomeScreen()));
      await tester.pump();
      expect(find.byKey(const ValueKey('home-two-columns')), findsOneWidget);
      expect(tester.getCenter(find.byKey(const ValueKey('monster'))).dx, lessThan(590));
      expect(tester.getCenter(find.byKey(const ValueKey('goal'))).dx, lessThan(590));
      expect(tester.getCenter(find.byKey(const ValueKey('topic-quantites'))).dx, greaterThan(590));
      expect(tester.getCenter(find.byKey(const ValueKey('topic-complements'))).dx, greaterThan(590));
      expect(tester.takeException(), isNull);
      for (final size in const [Size(820, 1180), Size(390, 844)]) {
        setSize(tester, size);
        await tester.pump();
        expect(find.byKey(const ValueKey('home-stacked')), findsOneWidget, reason: '$size');
        expect(find.byKey(const ValueKey('home-two-columns')), findsNothing, reason: '$size');
        expect(tester.takeException(), isNull, reason: '$size');
      }
    });
  });

  group('voice picker', () {
    final voices = frenchVoices([
      {'name': 'Thomas', 'locale': 'fr-FR'},
      {'name': 'Amélie', 'locale': 'fr-CA'},
    ]);

    testWidgets('lists the French voices, each with a listen button', (tester) async {
      final env = await TestEnv.create();
      env.speech.voices = voices;
      setSize(tester, const Size(1180, 820));
      await tester.pumpWidget(env.wrap(const HomeScreen()));
      await tester.pump();
      await openSettings(tester);
      expect(find.byKey(const ValueKey('voice-default')), findsOneWidget);
      expect(find.byKey(const ValueKey('voice-Thomas')), findsOneWidget);
      expect(find.byKey(const ValueKey('voice-Amélie')), findsOneWidget);
      expect(find.text('Canada'), findsOneWidget);
      // Listening says the sample with that voice, without choosing it.
      await tester.tap(find.byKey(const ValueKey('listen-Amélie')));
      await tester.pump();
      expect(env.speech.spoken.last, voicePreviewSentence);
      expect(env.speech.voice, const VoiceChoice(name: 'Amélie', locale: 'fr-CA'));
      expect(env.settings.value.voice, isNull);
      // Leaving the settings restores the engine to the chosen voice.
      await tester.tap(find.byKey(const ValueKey('settings-back')));
      await tester.pumpAndSettle();
      expect(env.speech.voice, isNull);
    });

    testWidgets('without a voice list, only the default voice is offered', (tester) async {
      final env = await TestEnv.create();
      setSize(tester, const Size(1180, 820));
      await tester.pumpWidget(env.wrap(const HomeScreen()));
      await tester.pump();
      await openSettings(tester);
      expect(find.byKey(const ValueKey('voice-default')), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w.key.toString().startsWith("[<'voice-") && w.key != const ValueKey('voice-default')),
          findsNothing);
      await tester.tap(find.byKey(const ValueKey('voice-default')));
      await tester.pump();
      expect(env.settings.value.voice, isNull);
    });

    testWidgets('a stored voice that disappeared shows the default one as selected', (tester) async {
      final env = await TestEnv.create();
      env.speech.voices = voices;
      await env.settings.update(env.settings.value.copyWith(voice: const VoiceChoice(name: 'Audrey', locale: 'fr-FR')));
      setSize(tester, const Size(1180, 820));
      await tester.pumpWidget(env.wrap(const HomeScreen()));
      await tester.pump();
      await openSettings(tester);
      expect(find.descendant(of: find.byKey(const ValueKey('voice-default')), matching: find.byIcon(Icons.radio_button_checked)),
          findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('voice-Thomas')), matching: find.byIcon(Icons.radio_button_checked)),
          findsNothing);
    });

    testWidgets('choosing a voice stores name and locale', (tester) async {
      final env = await TestEnv.create();
      env.speech.voices = voices;
      setSize(tester, const Size(1180, 820));
      await tester.pumpWidget(env.wrap(const HomeScreen()));
      await tester.pump();
      await openSettings(tester);
      await tester.tap(find.byKey(const ValueKey('voice-Amélie')));
      await tester.pump();
      expect(env.settings.value.voice, const VoiceChoice(name: 'Amélie', locale: 'fr-CA'));
    });
  });
}
