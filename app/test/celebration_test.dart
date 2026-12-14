import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mille_facons/math/topics.dart';
import 'package:mille_facons/screens/scene_player_screen.dart';
import 'package:mille_facons/shared/audio_service.dart';
import 'package:mille_facons/shared/rewards.dart';
import 'package:mille_facons/shared/ui/confetti.dart';

import 'helpers.dart';

void main() {
  final topic = topics.firstWhere((t) => t.id == 'basedix');
  final zoom = topic.scenes.firstWhere((s) => s.id == 'zoom');

  Future<void> doneOthers(TestEnv env, {int skip = 0}) async {
    final others = topic.scenes.where((s) => s.id != 'zoom').toList();
    for (final s in others.skip(skip)) {
      await env.rewards.completeScene(
          topicId: topic.id, sceneId: s.id, accessory: s.reward, topicFamily: topic.unlocks);
    }
  }

  Future<void> playZoom(WidgetTester tester, TestEnv env) async {
    useTabletSurface(tester);
    await tester.pumpWidget(env.wrap(ScenePlayerScreen(topic: topic, scene: zoom)));
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const ValueKey('times10')));
      await tester.pump(const Duration(milliseconds: 800));
    }
    await tester.tap(find.byKey(const ValueKey('done')));
    await tester.pump();
    await tester.pump();
  }

  test('only the scene that finishes the topic reports it, once', () {
    var p = const Progress();
    final ids = [for (final s in topic.scenes) s.id];
    for (var i = 0; i < ids.length; i++) {
      final (next, r) = p.complete(
          topicId: topic.id, sceneId: ids[i], accessory: topic.scenes[i].reward, topicSceneIds: ids);
      expect(r.topicCompleted, i == ids.length - 1, reason: ids[i]);
      p = next;
    }
    final (_, again) = p.complete(
        topicId: topic.id, sceneId: ids.last, accessory: topic.scenes.last.reward, topicSceneIds: ids);
    expect(again.topicCompleted, isFalse);
  });

  testWidgets('last scene of the topic: end screen, then the celebration', (tester) async {
    final env = await TestEnv.create();
    await env.settings.update(env.settings.value.copyWith(name: 'Sam'));
    await doneOthers(env);
    await playZoom(tester, env);
    expect(find.byKey(const ValueKey('celebration')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('continue')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('celebration')), findsOneWidget);
    expect(find.text('Bravo Sam !'), findsOneWidget);
    expect(find.text('Monstres retrouvés : 2 / 6'), findsOneWidget);
    expect(env.speech.spoken.join(' '), contains('Bravo Sam, tu as terminé le pays des unités, des dizaines et des centaines !'));
    expect(env.audio.played.last, Sfx.reward);
    expect(tester.widget<Confetti>(find.byType(Confetti)).animate, isTrue);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('reduced motion: static confetti', (tester) async {
    final env = await TestEnv.create();
    await env.settings.update(env.settings.value.copyWith(reducedMotion: true));
    await doneOthers(env);
    await playZoom(tester, env);
    await tester.tap(find.byKey(const ValueKey('continue')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<Confetti>(find.byType(Confetti)).animate, isFalse);
    expect(find.byKey(const ValueKey('celebration-continue')), findsOneWidget);
  });

  testWidgets('topic not complete: no celebration', (tester) async {
    final env = await TestEnv.create();
    await doneOthers(env, skip: 1);
    await playZoom(tester, env);
    await tester.tap(find.byKey(const ValueKey('continue')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('celebration')), findsNothing);
  });
}
